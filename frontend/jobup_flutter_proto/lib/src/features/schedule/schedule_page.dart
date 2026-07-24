import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../attendance/attendance_info_page.dart';
import '../attendance/models/attendance.dart';
import '../jobs/models/waitlist_preview.dart';
import '../jobs/providers/waitlist_preview_providers.dart';

typedef PastJob = ({String title, String info});

// 일정 항목별 식별자가 아직 없어 오늘의 확정 근무를 가리키는 임시 id다.
// 일정 상태를 서버 값으로 갱신하는 작업(다음 우선순위)에서 실제 일정 id로 대체한다.
const _todayScheduleId = 'schedule-today';
const _todayScheduleTitle = '송정동 반찬가게 포장 보조';

const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
const pastJobs = <PastJob>[
  (title: '신창동 꽃가게 포장', info: '3시간 · 39,000원 지급 완료'),
  (title: '월곡동 마트 재고 정리', info: '4시간 · 52,000원 지급 완료'),
  (title: '하남동 도시락 포장', info: '3시간 · 42,000원 지급 완료'),
];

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
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '2026년 7월',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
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
            padding: const EdgeInsets.all(18),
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
          )
        else
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text('대기 중인 신청이 없어요.'),
            ),
          ),
      ],
    );
  }
}

/// 대기 순번을 보여주는 카드. 신청 직후 결과 화면과 달리, 이 카드는 계속
/// 화면에 떠 있는 상태 표시라 롤렛 연출 없이 순번을 바로 보여준다.
class _WaitlistPreviewCard extends StatelessWidget {
  const _WaitlistPreviewCard({
    required this.waitlist,
    required this.isRefreshing,
    required this.onRefresh,
  });

  final WaitlistPreview waitlist;
  final bool isRefreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final remaining = waitlist.remaining;

    return Card(
      elevation: 0,
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colorScheme.errorContainer, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '대기중',
                    style: TextStyle(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: '대기 순번 새로고침',
                  onPressed: isRefreshing ? null : onRefresh,
                  style: IconButton.styleFrom(
                    backgroundColor: colorScheme.errorContainer.withValues(
                      alpha: 0.55,
                    ),
                    foregroundColor: colorScheme.onErrorContainer,
                  ),
                  icon: isRefreshing
                      ? SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onErrorContainer,
                          ),
                        )
                      : const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              waitlist.jobTitle,
              style: TextStyle(
                color: ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${waitlist.position}',
                    style: TextStyle(
                      color: colorScheme.onErrorContainer,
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
                      const Text(
                        '대기 순번',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        remaining > 0 ? '$remaining명 남았어요' : '다음 차례예요!',
                        style: const TextStyle(fontWeight: FontWeight.w700),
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

class _PastSchedules extends StatelessWidget {
  const _PastSchedules();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Card(
        color: blueSoft,
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('7월에 일한 횟수\n받은 돈 182,000원'),
              Text(
                '4번',
                style: TextStyle(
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
      ...pastJobs.map(
        (job) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFE0EADF),
              child: Icon(Icons.check, color: Color(0xFF315D3A)),
            ),
            title: Text(
              job.title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(job.info),
          ),
        ),
      ),
    ],
  );
}
