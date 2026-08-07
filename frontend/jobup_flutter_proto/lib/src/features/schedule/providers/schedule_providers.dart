import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../../jobs/providers/job_application_providers.dart';
import '../../settlement/models/settlement.dart';
import '../../settlement/providers/settlement_providers.dart';
import '../data/http_schedule_repository.dart';
import '../data/schedule_repository.dart';
import '../models/schedule.dart';

final scheduleRepositoryProvider = Provider<ScheduleRepository>((ref) {
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  if (memberId == null) {
    throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
  }
  return HttpScheduleRepository(
    apiClient: ref.watch(apiClientProvider),
    memberId: memberId,
  );
}, name: 'scheduleRepositoryProvider');

final confirmedSchedulesProvider =
    AsyncNotifierProvider<ConfirmedSchedulesController, List<Schedule>>(
      ConfirmedSchedulesController.new,
      name: 'confirmedSchedulesProvider',
    );

class ConfirmedSchedulesController extends AsyncNotifier<List<Schedule>> {
  @override
  Future<List<Schedule>> build() async {
    final repository = ref.watch(scheduleRepositoryProvider);
    final schedules = await repository.getConfirmedSchedules();
    // 이미 확정한 공고는 목록·상세에서 '이미 신청한 공고예요'로 막혀야 한다.
    // 대기 목록과 같은 방식으로 신청 상태 map에 기록한다(앱 재시작 후에도
    // 확정한 공고에 다시 신청 버튼이 열리지 않도록).
    final applications = ref.read(activeJobApplicationsProvider.notifier);
    for (final schedule in schedules) {
      final jobPostId = schedule.jobPostId;
      if (jobPostId != null) {
        applications.record(jobId: jobPostId, applicationId: schedule.id);
      }
    }
    return schedules;
  }

  void retry() => ref.invalidateSelf();

  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }

  void remove(String applicationId) {
    state = state.whenData(
      (schedules) => List.unmodifiable(
        schedules.where((schedule) => schedule.id != applicationId),
      ),
    );
  }
}

final scheduleCancellationProvider =
    AsyncNotifierProvider<ScheduleCancellationController, Set<String>>(
      ScheduleCancellationController.new,
      name: 'scheduleCancellationProvider',
    );

class ScheduleCancellationController extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async => const {};

  Future<bool> cancel(String applicationId) async {
    final current = state.value ?? const <String>{};
    if (current.contains(applicationId)) return false;

    state = AsyncData({...current, applicationId});
    try {
      await ref.read(jobApplicationRepositoryProvider).cancel(applicationId);
      ref
          .read(activeJobApplicationsProvider.notifier)
          .removeByApplicationId(applicationId);
      ref.read(confirmedSchedulesProvider.notifier).remove(applicationId);
      return true;
    } catch (_) {
      return false;
    } finally {
      final latest = state.value ?? const <String>{};
      state = AsyncData({...latest}..remove(applicationId));
    }
  }
}

/// 달력이 그리는 전체 목록: 확정된 근무 + 이미 끝낸 근무.
///
/// 끝낸 근무는 정산 내역에서 가져온다. 일정 쪽에서 따로 목록을 만들면 "지난
/// 근무 3건"과 "정산 내역 3건"이 서로 다른 숫자를 보여줄 수 있어서다.
final scheduleCalendarProvider = Provider<AsyncValue<List<Schedule>>>((ref) {
  final confirmed = ref.watch(confirmedSchedulesProvider);
  final settlement = ref.watch(settlementSummaryProvider);

  final error = confirmed.error ?? settlement.error;
  if (error != null) {
    return AsyncError(error, confirmed.stackTrace ?? StackTrace.current);
  }

  final confirmedList = confirmed.value;
  final summary = settlement.value;
  if (confirmedList == null || summary == null) return const AsyncLoading();

  final all = [...confirmedList, ...summary.records.map(_asSchedule)]
    ..sort((a, b) => a.startAt.compareTo(b.startAt));
  return AsyncData(List.unmodifiable(all));
}, name: 'scheduleCalendarProvider');

Schedule _asSchedule(SettlementRecord record) => Schedule(
  id: record.id,
  jobTitle: record.jobTitle,
  // 정산 내역에는 시각이 없다. 시작과 끝을 같게 두면 화면이 근무 시간 문구를
  // 대신 쓴다([Schedule.timeRangeLabel] 참고).
  startAt: record.workDate,
  endAt: record.workDate,
  pay: record.amount,
  status: ScheduleStatus.done,
  payoutLabel: record.status.label,
  workHoursLabel: record.workHoursLabel,
);

/// 사용자가 고른 날짜. 처음에는 오늘.
///
/// 달력이 펼쳐 보이는 주는 이 값에서 계산한다([visibleWeekStartProvider]).
/// 주 이동과 날짜 선택을 각각 상태로 두면 둘이 어긋난 채로 그려질 수 있어,
/// 고른 날짜 하나만 상태로 남겼다.
final selectedScheduleDateProvider =
    NotifierProvider<SelectedScheduleDateController, DateTime>(
      SelectedScheduleDateController.new,
      name: 'selectedScheduleDateProvider',
    );

class SelectedScheduleDateController extends Notifier<DateTime> {
  @override
  DateTime build() => today();

  void select(DateTime date) {
    state = DateTime(date.year, date.month, date.day);
  }

  /// 주 단위로 넘긴다. 고른 요일은 그대로 두어, 넘긴 주에서도 아래 상세가
  /// 화면에 보이는 날짜를 가리키게 한다.
  void moveWeeks(int delta) {
    state = state.add(Duration(days: 7 * delta));
  }

  /// 달 단위로 넘긴다. 월 달력을 펼쳤을 때 좌우 화살표·스와이프가 이걸 쓴다.
  ///
  /// 고른 '일'은 되도록 유지하되, 넘긴 달에 그 날짜가 없으면(예: 1월 31일 →
  /// 2월) 그 달의 마지막 날로 맞춘다.
  void moveMonths(int delta) {
    final current = state;
    final firstOfTarget = DateTime(current.year, current.month + delta, 1);
    final lastDay = DateTime(
      firstOfTarget.year,
      firstOfTarget.month + 1,
      0,
    ).day;
    state = DateTime(
      firstOfTarget.year,
      firstOfTarget.month,
      current.day <= lastDay ? current.day : lastDay,
    );
  }
}

/// 달력 띠를 주 단위로 접어 뒀는지, 달 전체로 펼쳤는지.
///
/// 띠의 제목을 누르면 주↔월이 토글된다. 펼침은 화면 표시 상태일 뿐이라
/// 날짜 선택([selectedScheduleDateProvider])과 따로 둔다.
final scheduleCalendarExpandedProvider =
    NotifierProvider<ScheduleCalendarExpandedController, bool>(
      ScheduleCalendarExpandedController.new,
      name: 'scheduleCalendarExpandedProvider',
    );

class ScheduleCalendarExpandedController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

/// 달력에서 지금 펼쳐 놓은 주의 월요일.
final visibleWeekStartProvider = Provider<DateTime>(
  (ref) => mondayOf(ref.watch(selectedScheduleDateProvider)),
  name: 'visibleWeekStartProvider',
);

DateTime today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

/// 그 주의 월요일. 달력을 월요일 시작으로 그린다.
DateTime mondayOf(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
