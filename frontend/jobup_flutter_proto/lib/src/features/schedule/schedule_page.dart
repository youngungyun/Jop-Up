import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../attendance/attendance_info_page.dart';
import '../attendance/models/attendance.dart';
import '../jobs/models/waitlist_preview.dart';
import '../jobs/providers/waitlist_preview_providers.dart';
import '../settlement/models/settlement.dart';
import '../settlement/providers/settlement_providers.dart';
import '../settlement/settlement_history_page.dart';

// 일정 항목별 식별자가 아직 없어 오늘의 확정 근무를 가리키는 임시 id다.
// 일정 상태를 서버 값으로 갱신하는 작업(다음 우선순위)에서 실제 일정 id로 대체한다.
const _todayScheduleId = 'schedule-today';
const _todayScheduleTitle = '송정동 반찬가게 포장 보조';

const weekdays = ['월', '화', '수', '목', '금', '토', '일'];

enum ScheduleView { upcoming, waiting, past }

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  ScheduleView _selectedView = ScheduleView.upcoming;

  @override
  Widget build(BuildContext context) => ListView(
    padding: AppSizing.pagePadding,
    children: [
      const Text(
        '김영희님의 근무',
        style: TextStyle(color: blue, fontWeight: FontWeight.w800),
      ),
      Text('내 일정', style: Theme.of(context).textTheme.headlineLarge),
      const Text('확정된 일과 지난 근무를 한눈에 확인하세요.'),
      const SizedBox(height: 20),
      const _CalendarCard(),
      const SizedBox(height: 16),
      SegmentedButton<ScheduleView>(
        // 글꼴을 키우면 체크 아이콘까지 들어갈 폭이 없어 라벨이 두 줄로 접힌다.
        // 어느 칸이 켜졌는지는 배경색으로 이미 드러나므로 아이콘을 뺀다.
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: ScheduleView.upcoming, label: Text('예정된 일')),
          ButtonSegment(value: ScheduleView.waiting, label: Text('대기중인 일')),
          ButtonSegment(value: ScheduleView.past, label: Text('지난 일')),
        ],
        selected: {_selectedView},
        onSelectionChanged: (value) =>
            setState(() => _selectedView = value.first),
      ),
      const SizedBox(height: 16),
      switch (_selectedView) {
        ScheduleView.upcoming => const _UpcomingSchedules(),
        ScheduleView.waiting => const _WaitingSchedules(),
        ScheduleView.past => const _PastSchedules(),
      },
    ],
  );
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSizing.cardPadding),
      child: Column(
        children: [
          // 글꼴을 키우면 좁은 화면(320px)에서 두 문구가 부딪힌다.
          // 건수는 그대로 두고 달 표시가 남는 폭만 쓰게 한다.
          const Row(
            children: [
              Expanded(
                child: Text(
                  '2026년 7월',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ),
              SizedBox(width: 8),
              Text(
                '확정 3건',
                style: TextStyle(color: blue, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(weekdays.length, (index) {
              final selected = index == 2;
              return Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? blue : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        weekdays[index],
                        style: TextStyle(
                          color: selected ? Colors.white : muted,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '${13 + index}',
                        style: TextStyle(
                          color: selected ? Colors.white : ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (index >= 2 && index <= 4)
                        Icon(
                          Icons.circle,
                          size: 6,
                          color: selected ? Colors.white : blue,
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    ),
  );
}

class _UpcomingSchedules extends StatelessWidget {
  const _UpcomingSchedules();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          color: blue,
          child: Padding(
            padding: const EdgeInsets.all(AppSizing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '오늘 · 확정',
                  style: TextStyle(
                    color: blueSoft,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '송정동 반찬가게 포장 보조',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  '오후 2:00~5:00 · 3시간',
                  style: TextStyle(color: blueSoft),
                ),
                const SizedBox(height: 14),
                const Text(
                  '가는 길  버스로 약 18분\n받는 돈  39,000원',
                  style: TextStyle(color: Colors.white, height: 1.7),
                ),
                const SizedBox(height: 14),
                FilledButton.tonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AttendanceInfoPage(
                        scheduleId: _todayScheduleId,
                        scheduleTitle: _todayScheduleTitle,
                        stage: AttendanceStage.checkIn,
                      ),
                    ),
                  ),
                  child: const Text('출근 인증하기'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AttendanceInfoPage(
                        scheduleId: _todayScheduleId,
                        scheduleTitle: _todayScheduleTitle,
                        stage: AttendanceStage.checkOut,
                      ),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white54),
                  ),
                  child: const Text('퇴근 인증하기'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const SectionTitle(kicker: '다가오는 일정', title: '앞으로 2건이 있어요'),
        const SizedBox(height: 10),
        const SimpleSchedule(
          day: '목 16',
          label: '내일 · 오전 9:00',
          title: '수완동 마트 진열 보조',
          info: '오전 9:00~오후 1:00 · 48,000원',
        ),
        const SizedBox(height: 10),
        const SimpleSchedule(
          day: '금 17',
          label: '모레 · 오전 10:30',
          title: '운남동 어린이집 주방 정리',
          info: '오전 10:30~오후 1:30 · 39,000원',
        ),
      ],
    );
  }
}

class _WaitingSchedules extends ConsumerWidget {
  const _WaitingSchedules();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waitlistState = ref.watch(waitlistPreviewProvider);
    final waitlist = waitlistState.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle(kicker: '대기중인 신청', title: '자리가 나면 알려드릴게요'),
        const SizedBox(height: 10),
        if (waitlist != null)
          _WaitlistPreviewCard(
            waitlist: waitlist,
            isRefreshing: waitlistState.isLoading,
            onRefresh: () =>
                ref.read(waitlistPreviewProvider.notifier).refresh(),
            onAccept: () => _confirmWaitlistOffer(context, ref),
          )
        else
          const Card(
            child: Padding(
              padding: EdgeInsets.all(AppSizing.cardPadding),
              child: Text('대기 중인 신청이 없어요.'),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmWaitlistOffer(
    BuildContext context,
    WidgetRef ref,
  ) async {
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
        .read(waitlistPreviewProvider.notifier)
        .acceptOffer();
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      accepted ? '근무를 수락했어요.' : '근무를 수락하지 못했어요. 다시 시도해 주세요.',
    );
  }
}

/// 내 앞의 대기자 수와 자리 발생 여부를 보여주는 카드.
class _WaitlistPreviewCard extends StatelessWidget {
  const _WaitlistPreviewCard({
    required this.waitlist,
    required this.isRefreshing,
    required this.onRefresh,
    required this.onAccept,
  });

  final WaitlistPreview waitlist;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    final canAccept = waitlist.canAccept;
    final waitlistNumber = waitlist.waitlistNumber;
    final aheadCount = waitlist.aheadCount;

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
                Row(
                  children: [
                    const Icon(
                      Icons.hourglass_top,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      canAccept ? '수락 가능' : '대기중',
                      style: TextStyle(
                        color: blueSoft,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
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
            const SizedBox(height: 6),
            Text(
              waitlist.jobTitle,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 16),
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
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '지금 수락하면 근무가 확정돼요.',
                          style: TextStyle(color: Colors.white),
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
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$waitlistNumber',
                      style: TextStyle(
                        color: blue,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '현재 대기번호',
                          style: TextStyle(color: blueSoft, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          aheadCount > 0
                              ? '내 앞에 $aheadCount명이 기다리고 있어요.'
                              : '다음 자리가 나면 바로 알려드려요.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
}

/// "지난 일"은 정산까지 끝난(지급 완료) 근무만 보여준다. 프로필의 "정산
/// 내역"과 같은 provider를 봐서, 두 화면의 숫자가 서로 어긋나지 않는다.
/// 항목을 누르면 정산 화면과 똑같은 상세 팝업이 뜬다.
class _PastSchedules extends ConsumerWidget {
  const _PastSchedules();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryState = ref.watch(settlementSummaryProvider);

    return summaryState.when(
      data: (summary) => _PastSchedulesContent(summary: summary),
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            const Text('지난 근무를 불러오지 못했어요.'),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => ref.read(settlementSummaryProvider.notifier).retry(),
              child: const Text('다시 시도'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PastSchedulesContent extends StatelessWidget {
  const _PastSchedulesContent({required this.summary});

  final SettlementSummary summary;

  @override
  Widget build(BuildContext context) {
    final paidJobs = summary.records
        .where((record) => record.status == SettlementStatus.paid)
        .toList(growable: false);

    return Column(
      children: [
        Card(
          color: blueSoft,
          child: Padding(
            padding: const EdgeInsets.all(AppSizing.cardPadding),
            child: Row(
              children: [
                // 횟수는 그대로 두고 설명이 남는 폭만 쓰게 한다.
                Expanded(
                  child: Text(
                    '일한 횟수\n받은 돈 ${summary.totalPaidAmountLabel}',
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${paidJobs.length}번',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: blue,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (paidJobs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('아직 완료한 근무가 없어요.', style: TextStyle(color: muted)),
          )
        else
          ...paidJobs.map(
            (job) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => showSettlementDetailSheet(context, job),
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE0EADF),
                  child: Icon(Icons.check, color: Color(0xFF315D3A)),
                ),
                title: Text(
                  job.jobTitle,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text('${job.workHoursLabel} · ${job.amountLabel} 지급 완료'),
              ),
            ),
          ),
      ],
    );
  }
}
