import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'job_application_flow.dart';
import 'models/job.dart';
import 'providers/job_providers.dart';
import 'widgets/job_card.dart';

const _weekdays = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];

class HomePage extends ConsumerWidget {
  const HomePage({super.key, required this.openSchedule});

  final VoidCallback openSchedule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(jobFilterProvider);
    final jobsState = ref.watch(jobListProvider);

    // 목록을 아래로 당기면 서버에서 다시 조회한다.
    // 다른 사용자가 공고를 올리거나 취소해도 화면이 낡은 채로 남지 않도록.
    return RefreshIndicator(
      onRefresh: () => ref.read(jobListProvider.notifier).refresh(),
      child: ListView(
        // 내용이 짧아도 당길 수 있도록.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Text(
            _todayLabel(),
            style: TextStyle(color: blue, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            '김영희님, 오늘도\n좋은 일 찾아볼까요?',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 18),
          const _LocationCard(),
          const SizedBox(height: 16),
          _TodayScheduleCard(onOpenSchedule: openSchedule),
          const SizedBox(height: 16),
          _VoiceSearchButton(
            onPressed: () => showVoiceSheet(
              context,
              () => ref
                  .read(jobFilterProvider.notifier)
                  .select(JobFilter.available),
            ),
          ),
          const SizedBox(height: 28),
          const SectionTitle(kicker: '등록 주소 기준', title: '내 동네 일자리를 찾아보세요'),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: JobFilter.values
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(filter.label),
                        selected: selectedFilter == filter,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            ref.read(jobFilterProvider.notifier).select(filter),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          ...jobsState.when(
            data: (jobs) => jobs.isEmpty
                ? [
                    _EmptyJobs(
                      isFiltered: selectedFilter != JobFilter.all,
                      onResetFilter: () => ref
                          .read(jobFilterProvider.notifier)
                          .select(JobFilter.all),
                    ),
                  ]
                : [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        '${jobs.length}개의 일자리를 찾았어요',
                        style: const TextStyle(
                          color: muted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    ...jobs.map(
                      (job) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: JobCard(
                          job: job,
                          onTap: () => showJobSheet(context, job),
                        ),
                      ),
                    ),
                  ],
            loading: () => const [_JobsLoading()],
            error: (error, stackTrace) => [
              _JobsError(
                onRetry: () => ref.read(jobListProvider.notifier).retry(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JobsLoading extends StatelessWidget {
  const _JobsLoading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _EmptyJobs extends StatelessWidget {
  const _EmptyJobs({required this.isFiltered, required this.onResetFilter});

  final bool isFiltered;
  final VoidCallback onResetFilter;

  @override
  Widget build(BuildContext context) {
    if (isFiltered) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.black26),
            const SizedBox(height: 16),
            Text(
              '선택한 기준에 맞는 공고가 없어요',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              '조건을 바꾸거나 전체 일자리를 확인해 보세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: onResetFilter,
              child: const Text('조건 초기화'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(
            Icons.assignment_late_outlined,
            size: 48,
            color: Colors.black26,
          ),
          const SizedBox(height: 16),
          Text(
            '아직 등록된 공고가 없어요',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            '새 공고가 올라오면 여기에서 볼 수 있어요.\n잠시 후 다시 확인해 주세요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _JobsError extends StatelessWidget {
  const _JobsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        const Text('일자리를 불러오지 못했어요.'),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

class _LocationCard extends StatelessWidget {
  const _LocationCard();

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => showAppSnackBar(context, '현재는 광산구 전체 일자리를 보고 있어요.'),
    child: Card(
      color: blueSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.location_on, color: blue),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('일자리 지역', style: TextStyle(fontSize: 12, color: muted)),
                  Text(
                    '광주광역시 광산구',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '등록한 주소의 행정구역이 자동 적용돼요',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.blueGrey.shade700),
          ],
        ),
      ),
    ),
  );
}

String _todayLabel() {
  final today = DateTime.now();
  return '${today.month}월 ${today.day}일 ${_weekdays[today.weekday - 1]}';
}

class _TodayScheduleCard extends StatelessWidget {
  const _TodayScheduleCard({required this.onOpenSchedule});

  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) => Card(
    color: blue,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '오늘 예정된 일',
                style: TextStyle(color: blueSoft, fontWeight: FontWeight.w700),
              ),
              StatusChip('확정'),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '오후 2시까지 가면 돼요',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: Text(
                  '오후 2:00\n3시간',
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
              ),
              Expanded(
                child: Text(
                  '송정동 반찬가게 포장 보조\n집에서 버스로 약 18분',
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onOpenSchedule,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.directions_bus_outlined),
            label: const Text(
              '출근 정보 미리 보기',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}

class _VoiceSearchButton extends StatelessWidget {
  const _VoiceSearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFFFFDAD2),
      foregroundColor: const Color(0xFF7A271A),
      padding: const EdgeInsets.all(16),
      alignment: Alignment.centerLeft,
    ),
    icon: const CircleAvatar(
      backgroundColor: Color(0xFFA53B2A),
      foregroundColor: Colors.white,
      child: Icon(Icons.mic),
    ),
    label: const Padding(
      padding: EdgeInsets.only(left: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '말로 일자리 찾아보기',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          Text('“내일 오전에 가까운 일 찾아줘”', style: TextStyle(fontSize: 13)),
        ],
      ),
    ),
  );
}
