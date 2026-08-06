import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/format.dart';
import '../../shared/widgets/common_widgets.dart';
import '../attendance/attendance_info_page.dart';
import '../attendance/models/attendance.dart';
import '../jobs/job_application_flow.dart';
import '../jobs/models/waitlist_preview.dart';
import '../jobs/providers/waitlist_preview_providers.dart';
import '../settlement/providers/settlement_providers.dart';
import '../settlement/settlement_history_page.dart';
import 'models/schedule.dart';
import 'providers/schedule_providers.dart';

const weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 달력의 날짜 한 칸을 집기 위한 키.
///
/// 날짜 숫자는 금액·건수 같은 다른 문구와 겹치기 쉬워서, 문구 대신 이 키로
/// 찾는다.
ValueKey<String> scheduleDayKey(DateTime date) =>
    ValueKey('schedule-day-${date.year}-${date.month}-${date.day}');

/// 대기중인 신청 띠를 집기 위한 키. 문구가 대기 상태에 따라 바뀌어서 필요하다.
const waitlistBannerKey = ValueKey('schedule-waitlist-banner');

/// 달력 중심의 "내 일정" 화면.
///
/// 주 단위 달력에서 날짜를 고르면 그 날의 근무가 아래에 펼쳐진다. 예전에는
/// 달력이 고정값을 그리는 장식이었고 실제 목록은 예정·대기중·지난 세 갈래로
/// 나뉘어 있었는데, 그러면 "다음 주 화요일에 뭐 있지?"에 답할 수가 없었다.
///
/// 대기중인 신청은 달력 밖에 남겨 뒀다. 아직 날짜가 정해지지 않아 어느 칸에도
/// 놓을 수 없어서다.
class SchedulePage extends ConsumerWidget {
  const SchedulePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedScheduleDateProvider);
    final calendarState = ref.watch(scheduleCalendarProvider);

    final schedules = calendarState.value ?? const <Schedule>[];

    // 좌우 여백을 ListView가 아니라 항목마다 준다. 달력 띠만 여백을 좁게 잡아
    // 날짜 한 칸이 Android 최소 터치 크기(48dp)를 넘게 하려는 것이다.
    //
    // 대기중 띠는 스크롤 밖에 두어 화면 맨 아래에 붙여 둔다. 목록 안에 있으면
    // 스크롤을 내리는 순간 사라지는데, 자리가 났다는 소식은 언제든 보여야 한다.
    return Column(
      children: [
        Expanded(
          child: _scrollArea(
            context,
            ref,
            selectedDate,
            schedules,
            calendarState,
          ),
        ),
        const _WaitlistBanner(),
      ],
    );
  }

  Widget _scrollArea(
    BuildContext context,
    WidgetRef ref,
    DateTime selectedDate,
    List<Schedule> schedules,
    AsyncValue<List<Schedule>> calendarState,
  ) {
    return RefreshIndicator(
      // 이 화면엔 확정·완료 근무와 대기 띠가 함께 있으므로 당기면 모두 갱신한다.
      // 완료 근무는 정산에서 오므로 정산 요약도 함께 새로고침해야 최신 상태가 된다.
      onRefresh: () => Future.wait([
        ref.read(confirmedSchedulesProvider.notifier).refresh(),
        ref.read(settlementSummaryProvider.notifier).refresh(),
        ref.read(waitlistPreviewsProvider.notifier).refresh(),
      ]),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: AppSizing.pageTop),
        children: [
          _gutter(_MonthHeader(schedules: schedules)),
          const SizedBox(height: AppSizing.itemGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _WeekStrip(schedules: schedules),
          ),
          const SizedBox(height: AppSizing.itemGap),
          _gutter(_SelectedDayHeading(date: selectedDate)),
          const SizedBox(height: 10),
          ...switch (calendarState) {
            AsyncError() => [
              _gutter(
                _CalendarError(
                  onRetry: () =>
                      ref.read(confirmedSchedulesProvider.notifier).retry(),
                ),
              ),
            ],
            AsyncLoading() => const [_CalendarLoading()],
            _ => _dayContent(
              context,
              selectedDate,
              schedules,
            ).map(_gutter).toList(growable: false),
          },
          const SizedBox(height: AppSizing.pageBottom),
        ],
      ),
    );
  }

  Widget _gutter(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSizing.pageGutter),
    child: child,
  );

  List<Widget> _dayContent(
    BuildContext context,
    DateTime date,
    List<Schedule> schedules,
  ) {
    final ofDay = schedules
        .where((schedule) => isSameDay(schedule.day, date))
        .toList(growable: false);

    if (ofDay.isEmpty) return const [_RestDay()];

    return [
      for (final schedule in ofDay)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSizing.itemGap),
          child: schedule.status == ScheduleStatus.confirmed
              ? _ConfirmedScheduleCard(schedule: schedule)
              : _DoneScheduleCard(schedule: schedule),
        ),
    ];
  }
}

/// 펼쳐 놓은 주가 속한 달의 이름과 그 달의 근무 요약.
class _MonthHeader extends ConsumerWidget {
  const _MonthHeader({required this.schedules});

  final List<Schedule> schedules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(visibleWeekStartProvider);
    // 한 주가 두 달에 걸치면 목요일이 속한 달을 그 주의 달로 본다(ISO 8601).
    final anchor = weekStart.add(const Duration(days: 3));

    final ofMonth = schedules
        .where(
          (schedule) =>
              schedule.day.year == anchor.year &&
              schedule.day.month == anchor.month,
        )
        .toList(growable: false);
    final total = ofMonth.fold(0, (sum, schedule) => sum + schedule.pay);

    return Row(
      children: [
        Expanded(
          child: Text(
            '${anchor.year}년 ${anchor.month}월',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          ofMonth.isEmpty ? '근무 없음' : '${ofMonth.length}건 · ${wonLabel(total)}',
          style: const TextStyle(color: blue, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

/// 월요일부터 일요일까지 한 주를 보여주는 달력 띠.
///
/// 좌우로 밀거나 화살표로 주를 넘긴다. 근무가 있는 날은 아래에 점이 붙는다.
/// 가운데 제목을 누르면 그 달 전체 달력으로 펼쳐지고, 다시 누르면 접힌다.
/// 펼친 상태에서는 화살표·스와이프가 주가 아니라 달 단위로 움직인다.
class _WeekStrip extends ConsumerWidget {
  const _WeekStrip({required this.schedules});

  final List<Schedule> schedules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weekStart = ref.watch(visibleWeekStartProvider);
    final selected = ref.watch(selectedScheduleDateProvider);
    final controller = ref.read(selectedScheduleDateProvider.notifier);
    final expanded = ref.watch(scheduleCalendarExpandedProvider);
    final now = today();
    // 한 주가 두 달에 걸치면 목요일이 속한 달을 그 주의 달로 본다(ISO 8601).
    final anchor = weekStart.add(const Duration(days: 3));

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: AppSizing.tilePadding,
        ),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: expanded ? '이전 달' : '이전 주',
                  onPressed: () => expanded
                      ? controller.moveMonths(-1)
                      : controller.moveWeeks(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  // 제목을 누르면 주↔월을 오간다. 펼침 여부를 화살표로 알린다.
                  child: InkWell(
                    onTap: () => ref
                        .read(scheduleCalendarExpandedProvider.notifier)
                        .toggle(),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              expanded
                                  ? '${anchor.year}년 ${anchor.month}월'
                                  : _weekRangeLabel(weekStart),
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            expanded ? Icons.expand_less : Icons.expand_more,
                            size: 18,
                            color: muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: expanded ? '다음 달' : '다음 주',
                  onPressed: () => expanded
                      ? controller.moveMonths(1)
                      : controller.moveWeeks(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (expanded)
              _MonthGrid(
                anchor: anchor,
                schedules: schedules,
                selected: selected,
                now: now,
                onSelect: controller.select,
                onSwipe: controller.moveMonths,
              )
            else
              // 밀어서 주를 넘긴다. 손가락 방향과 달력이 움직이는 방향을 맞춘다.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity == 0) return;
                  controller.moveWeeks(velocity < 0 ? 1 : -1);
                },
                child: Row(
                  children: List.generate(weekdays.length, (index) {
                    final date = weekStart.add(Duration(days: index));
                    return Expanded(
                      child: _DayCell(
                        key: scheduleDayKey(date),
                        date: date,
                        weekdayLabel: weekdays[index],
                        isSelected: isSameDay(date, selected),
                        isToday: isSameDay(date, now),
                        hasSchedule: schedules.any(
                          (schedule) => isSameDay(schedule.day, date),
                        ),
                        onTap: () => controller.select(date),
                      ),
                    );
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _weekRangeLabel(DateTime weekStart) {
    final end = weekStart.add(const Duration(days: 6));
    if (weekStart.month == end.month) {
      return '${weekStart.month}월 ${weekStart.day}일~${end.day}일';
    }
    return '${weekStart.month}월 ${weekStart.day}일~${end.month}월 ${end.day}일';
  }
}

/// 한 달 전체를 월~일 6줄로 그리는 달력.
///
/// 띠의 제목을 눌러 펼쳤을 때만 나타난다. 달의 앞뒤를 메우는 다른 달 날짜는
/// 흐리게 두되 고를 수는 있게 한다 — 달 경계의 근무도 바로 짚을 수 있어야 한다.
class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.anchor,
    required this.schedules,
    required this.selected,
    required this.now,
    required this.onSelect,
    required this.onSwipe,
  });

  final DateTime anchor;
  final List<Schedule> schedules;
  final DateTime selected;
  final DateTime now;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<int> onSwipe;

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(anchor.year, anchor.month, 1);
    final gridStart = mondayOf(firstOfMonth);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity == 0) return;
        onSwipe(velocity < 0 ? 1 : -1);
      },
      child: Column(
        children: [
          // 요일 머리글은 한 줄만 둔다. 칸마다 요일을 붙이면 달 격자가 복잡해진다.
          Row(
            children: [
              for (final label in weekdays)
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var week = 0; week < 6; week++)
            Row(
              children: List.generate(weekdays.length, (day) {
                final date = gridStart.add(Duration(days: week * 7 + day));
                return Expanded(
                  child: _DayCell(
                    key: scheduleDayKey(date),
                    date: date,
                    weekdayLabel: weekdays[day],
                    isSelected: isSameDay(date, selected),
                    isToday: isSameDay(date, now),
                    hasSchedule: schedules.any(
                      (schedule) => isSameDay(schedule.day, date),
                    ),
                    isOutsideMonth: date.month != anchor.month,
                    showWeekday: false,
                    onTap: () => onSelect(date),
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.date,
    required this.weekdayLabel,
    required this.isSelected,
    required this.isToday,
    required this.hasSchedule,
    required this.onTap,
    this.showWeekday = true,
    this.isOutsideMonth = false,
  });

  final DateTime date;
  final String weekdayLabel;
  final bool isSelected;
  final bool isToday;
  final bool hasSchedule;
  final VoidCallback onTap;

  /// 칸 안에 요일 글자를 넣을지. 주 띠에서는 켜고, 월 격자에서는 머리글로
  /// 대신하므로 끈다.
  final bool showWeekday;

  /// 월 격자에서 앞뒤를 메우는 다른 달의 날짜인지. 흐리게 표시한다.
  final bool isOutsideMonth;

  @override
  Widget build(BuildContext context) {
    final dayColor = isSelected
        ? Colors.white
        : isToday
        ? blue
        : isOutsideMonth
        ? muted.withValues(alpha: 0.55)
        : ink;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${date.month}월 ${date.day}일 $weekdayLabel요일'
          '${hasSchedule ? ', 근무 있음' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            children: [
              if (showWeekday) ...[
                Text(
                  weekdayLabel,
                  style: TextStyle(
                    color: isSelected ? blue : muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? blue : Colors.transparent,
                  shape: BoxShape.circle,
                  border: isToday && !isSelected
                      ? Border.all(color: blue, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${date.day}',
                  style: TextStyle(
                    color: dayColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              // 점 자리는 근무가 없어도 비워 두어 줄 높이가 흔들리지 않게 한다.
              SizedBox(
                height: 6,
                child: hasSchedule
                    ? Icon(
                        Icons.circle,
                        size: 6,
                        color: isSelected
                            ? blue
                            : blue.withValues(
                                alpha: isOutsideMonth ? 0.35 : 0.7,
                              ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 근무가 없는 날. 빈 화면 대신 예정된 일이 없다고 말해 준다.
class _RestDay extends StatelessWidget {
  const _RestDay();

  @override
  Widget build(BuildContext context) {
    // 카드로 감싸지 않는다. 빈 날에 흰 박스를 두면 아무것도 없다는 사실보다
    // 박스가 먼저 눈에 들어온다.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          const Icon(Icons.event_available_outlined, size: 44, color: blue),
          const SizedBox(height: 14),
          Text(
            '예정된 일이\n없습니다!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ],
      ),
    );
  }
}

/// 아직 하지 않은 확정 근무. 출퇴근 인증으로 이어지는 카드다.
class _ConfirmedScheduleCard extends ConsumerWidget {
  const _ConfirmedScheduleCard({required this.schedule});

  final Schedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCancelling = ref.watch(
      scheduleCancellationProvider.select(
        (state) => state.value?.contains(schedule.id) ?? false,
      ),
    );
    return Card(
      color: blue,
      child: Padding(
        padding: const EdgeInsets.all(AppSizing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              schedule.status.label,
              style: TextStyle(color: blueSoft, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              schedule.jobTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              schedule.timeRangeLabel,
              style: const TextStyle(color: blueSoft),
            ),
            const SizedBox(height: 14),
            Text(
              [
                if (schedule.travelLabel case final travel?) '가는 길  $travel',
                '받는 돈  ${schedule.payLabel}',
              ].join('\n'),
              style: const TextStyle(color: Colors.white, height: 1.7),
            ),
            const SizedBox(height: 14),
            // 출근·퇴근 인증 버튼은 같은 흰 박스로 둔다. 파란 카드 위에서 더
            // 밝게 보이도록 흰 테두리에 옅은 흰색을 채운다.
            // 이미 출근 인증을 마쳤으면 출근 버튼은 연두색으로 바꾸고 비활성화한다.
            OutlinedButton(
              onPressed: schedule.isCheckedIn
                  ? null
                  : () => _openAttendance(context, AttendanceStage.checkIn),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                side: const BorderSide(color: Colors.white),
                disabledForegroundColor: const Color(0xFF1B5E20),
                disabledBackgroundColor: const Color(0xFFB7E4C7),
              ).copyWith(
                side: schedule.isCheckedIn
                    ? const WidgetStatePropertyAll(
                        BorderSide(color: Color(0xFFB7E4C7)),
                      )
                    : null,
              ),
              child: Text(schedule.isCheckedIn ? '출근 완료' : '출근 인증하기'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () =>
                  _openAttendance(context, AttendanceStage.checkOut),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                side: const BorderSide(color: Colors.white),
              ),
              child: const Text('퇴근 인증하기'),
            ),
            const SizedBox(height: 8),
            // 취소와 상세는 한 줄에 양끝으로 둔다. 공고와 연결된 근무만 상세를
            // 열 수 있어(정산에서 온 지난 근무는 공고가 없다), 상세 버튼이 없으면
            // 취소만 왼쪽에 남는다. 취소는 되돌릴 수 없는 동작이라 빨간 박스로.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: isCancelling
                      ? null
                      : () => _confirmCancellation(context, ref),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFD32F2F),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white24,
                    disabledForegroundColor: Colors.white70,
                  ),
                  child: Text(isCancelling ? '취소 처리 중...' : '신청 취소'),
                ),
                if (schedule.jobPostId case final jobPostId?)
                  TextButton(
                    onPressed: () => showJobSheet(context, jobPostId),
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('자세히 보기'),
                        Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openAttendance(BuildContext context, AttendanceStage stage) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AttendanceInfoPage(
          scheduleId: schedule.id,
          scheduleTitle: schedule.jobTitle,
          stage: stage,
          // 퇴근 완료 화면 영수증에 쓸 근무 시간·총 지급액.
          workTimeLabel: schedule.timeRangeLabel,
          payLabel: schedule.payLabel,
        ),
      ),
    );
  }

  Future<void> _confirmCancellation(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('신청을 취소할까요?'),
        content: const Text('근무가 임박했다면 서버 정책에 따라 활동이 제한될 수 있어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('계속 참여하기'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('신청 취소'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final cancelled = await ref
        .read(scheduleCancellationProvider.notifier)
        .cancel(schedule.id);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      cancelled ? '신청을 취소했어요.' : '신청을 취소하지 못했어요. 다시 시도해 주세요.',
    );
  }
}

/// 이미 끝낸 근무. 누르면 정산 화면과 같은 상세 팝업이 뜬다.
class _DoneScheduleCard extends ConsumerWidget {
  const _DoneScheduleCard({required this.schedule});

  final Schedule schedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: ListTile(
      onTap: () => _openDetail(context, ref),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFE0EADF),
        child: Icon(Icons.check, color: Color(0xFF315D3A)),
      ),
      title: Text(
        schedule.jobTitle,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        [
          schedule.timeRangeLabel,
          '${schedule.payLabel} ${schedule.payoutLabel ?? ''}'.trim(),
        ].where((part) => part.isNotEmpty).join(' · '),
      ),
    ),
  );

  Future<void> _openDetail(BuildContext context, WidgetRef ref) async {
    final summary = ref.read(settlementSummaryProvider).value;
    final record = summary?.records
        .where((candidate) => candidate.id == schedule.id)
        .firstOrNull;
    if (record == null) return;
    await showSettlementDetailSheet(context, record);
  }
}

class _SelectedDayHeading extends StatelessWidget {
  const _SelectedDayHeading({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Text(
    '${date.month}월 ${date.day}일 ${weekdays[date.weekday - 1]}요일',
    style: Theme.of(context).textTheme.titleMedium,
  );
}

class _CalendarLoading extends StatelessWidget {
  const _CalendarLoading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _CalendarError extends StatelessWidget {
  const _CalendarError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        const Text('일정을 불러오지 못했어요.'),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

/// 화면 맨 아래에 붙어 있는 대기중 신청 띠. 누르면 상세 시트가 열린다.
///
/// 대기중 카드를 목록 안에 펼쳐 두지 않는 이유는 달력이 주인공이어야 해서다.
/// 그렇다고 서랍에 접어 두지도 않았다 — 수락 창이 짧은 알림이라 사용자가
/// 열어보지 않으면 자리를 놓친다. 스크롤과 무관하게 늘 같은 자리에 있고,
/// 자리가 나면 색과 문구가 바뀌어 눈에 들어온다.
class _WaitlistBanner extends ConsumerWidget {
  const _WaitlistBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final previews = ref.watch(waitlistPreviewsProvider).value ?? const [];
    // 대기중인 신청이 없으면 띠째 사라진다.
    final waitlist = mostUrgentWaitlist(previews);
    if (waitlist == null) return const SizedBox.shrink();

    final canAccept = waitlist.canAccept;
    final background = canAccept ? const Color(0xFF087A5B) : blueSoft;
    final foreground = canAccept ? Colors.white : const Color(0xFF042C53);
    final others = previews.length - 1;

    // 배경을 따로 깔지 않는다. 띠가 스크롤 영역 밖에 있어 목록이 밑으로
    // 지나가지 않으므로, 판을 하나 더 두면 흰 박스만 눈에 남는다.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizing.pageGutter,
        8,
        AppSizing.pageGutter,
        12,
      ),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: waitlistBannerKey,
          onTap: () => _openWaitlistSheet(context, initialId: waitlist.id),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(
                  canAccept ? Icons.notifications_active : Icons.hourglass_top,
                  size: 20,
                  color: foreground,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    canAccept
                        ? '자리 났어요 · 수락하기'
                        : '대기 ${waitlist.waitlistNumber}번 · ${waitlist.jobTitle}',
                    // 띠는 어떤 경우에도 한 줄이어야 달력을 밀어내지 않는다.
                    // 공고 이름이 길면 잘라 낸다 — 상세는 눌러서 본다.
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                // 나머지 건수는 배지로만 알린다. 띠는 어떤 경우에도 한 줄이어야
                // 달력을 밀어내지 않는다.
                if (others > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: canAccept ? Colors.white24 : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '외 $others건',
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
                Icon(Icons.chevron_right, size: 20, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 대기중인 신청 상세. 띠를 누르면 올라온다.
///
/// [initialId]는 띠가 가리키던 신청. 여러 건일 때 띠에서 본 것과 다른 카드가
/// 먼저 뜨면 무엇을 누른 건지 헷갈리므로, 그 건을 첫 장으로 연다.
Future<void> _openWaitlistSheet(
  BuildContext context, {
  required String initialId,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheetContext) => SizedBox(
    // 좌우로 넘기는 카드라 높이가 장마다 달라지면 화면이 출렁인다.
    // 시트 높이를 먼저 정하고, 넘치는 카드는 그 안에서 스크롤하게 둔다.
    height: MediaQuery.sizeOf(sheetContext).height * 0.82,
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 0, 0, AppSizing.pageBottom),
        child: _WaitlistSheetBody(initialId: initialId),
      ),
    ),
  ),
);

class _WaitlistSheetBody extends ConsumerStatefulWidget {
  const _WaitlistSheetBody({required this.initialId});

  final String initialId;

  @override
  ConsumerState<_WaitlistSheetBody> createState() => _WaitlistSheetBodyState();
}

class _WaitlistSheetBodyState extends ConsumerState<_WaitlistSheetBody> {
  PageController? _controller;
  int _page = 0;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final waitlistState = ref.watch(waitlistPreviewsProvider);
    final previews = waitlistState.value ?? const <WaitlistPreview>[];

    if (previews.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSizing.pageGutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionTitle(kicker: '대기중인 신청', title: '자리가 나면 알려드릴게요'),
            SizedBox(height: 12),
            Card(
              child: Padding(
                padding: EdgeInsets.all(AppSizing.cardPadding),
                child: Text('대기 중인 신청이 없어요.'),
              ),
            ),
          ],
        ),
      );
    }

    // 첫 장은 띠가 가리키던 신청. 목록이 줄어들면 범위를 벗어날 수 있어
    // 매번 가둔다.
    final controller = _controller ??= PageController(
      initialPage: _initialPageOf(previews),
    );
    _page = _page.clamp(0, previews.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizing.pageGutter),
          child: SectionTitle(
            kicker: previews.length > 1
                ? '대기중인 신청 ${previews.length}건'
                : '대기중인 신청',
            title: '자리가 나면 알려드릴게요',
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: PageView.builder(
            controller: controller,
            itemCount: previews.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final preview = previews[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizing.pageGutter,
                ),
                child: SingleChildScrollView(
                  child: _WaitlistPreviewCard(
                    waitlist: preview,
                    isRefreshing: waitlistState.isLoading,
                    onRefresh: () =>
                        ref.read(waitlistPreviewsProvider.notifier).refresh(),
                    onAccept: () => _confirmWaitlistOffer(context, preview.id),
                    onCancel: () => _confirmWaitlistCancel(context, preview.id),
                  ),
                ),
              );
            },
          ),
        ),
        if (previews.length > 1) ...[
          const SizedBox(height: 14),
          _PageDots(count: previews.length, current: _page),
        ],
      ],
    );
  }

  int _initialPageOf(List<WaitlistPreview> previews) {
    final index = previews.indexWhere(
      (preview) => preview.id == widget.initialId,
    );
    final page = index < 0 ? 0 : index;
    _page = page;
    return page;
  }

  Future<void> _confirmWaitlistOffer(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('근무를 수락할까요?'),
        content: const Text('수락하면 이 근무가 확정돼요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('아니요'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('수락하기'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final accepted = await ref
        .read(waitlistPreviewsProvider.notifier)
        .acceptOffer(id);
    if (!context.mounted) return;

    // 남은 대기가 없으면 시트를 닫아 달력으로 돌려보낸다. 띠도 함께 사라져,
    // 처리가 끝났다는 사실이 화면으로 드러난다. 다른 대기가 남아 있으면
    // 시트를 열어 둔 채 그 목록을 계속 보게 한다.
    final remaining = ref.read(waitlistPreviewsProvider).value ?? const [];
    if (accepted && remaining.isEmpty) Navigator.of(context).pop();
    showAppSnackBar(
      context,
      accepted ? '근무를 수락했어요.' : '근무를 수락하지 못했어요. 다시 시도해 주세요.',
    );
  }

  Future<void> _confirmWaitlistCancel(BuildContext context, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('대기 신청을 취소할까요?'),
        content: const Text('취소하면 이 공고의 대기열에서 빠져요. 나중에 다시 신청할 수 있어요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('계속 대기하기'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('대기 취소'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final canceled = await ref
        .read(waitlistPreviewsProvider.notifier)
        .cancel(id);
    if (!context.mounted) return;

    // 남은 대기가 없으면 시트를 닫아 달력으로 돌려보낸다.
    final remaining = ref.read(waitlistPreviewsProvider).value ?? const [];
    if (canceled && remaining.isEmpty) Navigator.of(context).pop();
    showAppSnackBar(
      context,
      canceled ? '대기 신청을 취소했어요.' : '대기 취소에 실패했어요. 다시 시도해 주세요.',
    );
  }
}

/// 몇 번째 대기 신청을 보고 있는지 알려주는 점.
class _PageDots extends StatelessWidget {
  const _PageDots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '대기 신청 $count건 중 ${current + 1}번째',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < count; index++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            height: 9,
            // 지금 보는 점은 길게 늘여 둔다. 색만 다르게 하면 시야가 흐린
            // 사용자에게는 구분이 잘 되지 않는다.
            width: index == current ? 26 : 9,
            decoration: BoxDecoration(
              color: index == current ? blue : blue.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
      ],
    ),
  );
}

/// 대기 중인 근무의 날짜·시간·급여.
///
/// 라벨을 값 위에 작게 얹고 값에 폭을 다 내줬다. 좌우로 나란히 두면 라벨이
/// 가져간 폭 때문에 글자를 키운 화면에서 시각 범위가 두 줄로 접힌다.
/// 시니어 사용자가 훑을 때 "날짜"보다 "8월 3일 월요일"이 먼저 읽혀야 한다.
class _WaitlistWorkDetail extends StatelessWidget {
  const _WaitlistWorkDetail({required this.waitlist});

  final WaitlistPreview waitlist;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (waitlist.workDateLabel case final date?) ('날짜', date),
      if (waitlist.workTimeLabel case final time?) ('시간', time),
      if (waitlist.workDurationLabel case final duration?) ('총 시간', duration),
      if (waitlist.payLabel case final pay?) ('받는 돈', pay),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, (label, value)) in rows.indexed) ...[
            if (index > 0) const SizedBox(height: 14),
            Text(
              label,
              style: TextStyle(
                color: blueSoft,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 대기번호를 담은 흰 배지.
///
/// 번호가 바뀌면 아래에서 위로 밀려 올라오며 교체된다. 새로고침을 눌렀을 때
/// 순번이 실제로 줄었는지를 눈으로 좇을 수 있어야 해서다. 숫자만 조용히
/// 갈아끼우면 바뀐 줄 모르고 다시 누르게 된다.
class _WaitlistNumberBadge extends StatelessWidget {
  const _WaitlistNumberBadge({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 320),
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.5),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: Container(
      // 자릿수가 늘어도 숫자가 잘리지 않도록 고정 폭 대신 최소 폭을 준다.
      key: ValueKey(number),
      constraints: const BoxConstraints(minWidth: 62, minHeight: 62),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(31),
      ),
      child: Text(
        '$number',
        style: TextStyle(
          color: blue,
          fontSize: 26,
          fontWeight: FontWeight.w900,
        ),
      ),
    ),
  );
}

/// 내 앞의 대기자 수와 자리 발생 여부를 보여주는 카드.
class _WaitlistPreviewCard extends StatelessWidget {
  const _WaitlistPreviewCard({
    required this.waitlist,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onAccept,
    required this.onCancel,
  });

  final WaitlistPreview waitlist;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onAccept;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canAccept = waitlist.canAccept;
    final waitlistNumber = waitlist.waitlistNumber;

    return Card(
      color: canAccept ? const Color(0xFF087A5B) : blue,
      child: Padding(
        padding: const EdgeInsets.all(AppSizing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.hourglass_top,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          canAccept ? '수락 가능' : '대기중',
                          style: TextStyle(
                            color: blueSoft,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '대기 상태 새로고침',
                  onPressed: isRefreshing ? null : onRefresh,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white24,
                    foregroundColor: Colors.white,
                  ),
                  icon: isRefreshing
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              waitlist.jobTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),
            // 언제 일하는 자리인지 모르면 수락할지 판단할 수 없다. 날짜·시간·
            // 급여를 한 덩어리로 묶어 카드 안에서 가장 읽기 쉬운 자리에 둔다.
            _WaitlistWorkDetail(waitlist: waitlist),
            const SizedBox(height: 18),
            if (canAccept) ...[
              const Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.notifications_active,
                      color: Color(0xFF087A5B),
                      size: 30,
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '자리 났어요',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          '지금 수락하면 근무가 확정돼요.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: isRefreshing ? null : onAccept,
                  child: const Text('근무 수락'),
                ),
              ),
            ] else
              // 대기번호만 크게 보여준다. "내 앞에 N명" 같은 설명을 덧붙이면
              // 같은 사실을 두 번 말하게 되고, 정작 번호가 묻힌다.
              // 라벨과 번호를 양끝으로 벌리면 가운데가 텅 빈다. 한 덩어리로
              // 묶어 가운데에 둔다.
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      '현재 대기번호',
                      style: TextStyle(
                        color: blueSoft,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _WaitlistNumberBadge(number: waitlistNumber),
                ],
              ),
            // 대기 상태에서도 스스로 대기열에서 빠질 수 있게 취소를 둔다.
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: isRefreshing ? null : onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('대기 취소'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
