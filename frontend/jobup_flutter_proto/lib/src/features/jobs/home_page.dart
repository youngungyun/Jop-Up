import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'job_application_flow.dart';
import 'models/job.dart';
import 'providers/job_providers.dart';
import 'widgets/job_card.dart';

/// 음성 검색 버튼을 테스트에서 찾기 위한 키.
const voiceSearchButtonKey = ValueKey('home-voice-search');

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(jobFilterProvider);
    final jobsState = ref.watch(jobListProvider);

    // 목록을 아래로 당기면 서버에서 다시 조회한다.
    // 다른 사용자가 공고를 올리거나 취소해도 화면이 낡은 채로 남지 않도록.
    return RefreshIndicator(
      onRefresh: () => ref.read(jobListProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSizing.pagePadding,
        children: [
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
                        backgroundColor: paper,
                        selectedColor: blueSoft,
                        labelStyle: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(
                          color: selectedFilter == filter
                              ? blue
                              : const Color(0xFFC5C6D0),
                        ),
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
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: '말로 일자리 찾아보기',
              child: FilledButton.tonalIcon(
                key: voiceSearchButtonKey,
                onPressed: () => showVoiceSheet(
                  context,
                  () => ref
                      .read(jobFilterProvider.notifier)
                      .select(JobFilter.available),
                ),
                icon: const Icon(Icons.mic_outlined),
                label: const Text('말로 찾기'),
              ),
            ),
          ),
          const SizedBox(height: AppSizing.itemGap),
          ...jobsState.when(
            data: (jobs) => jobs.isEmpty
                ? [
                    _EmptyJobs(
                      isFiltered: selectedFilter != JobFilter.all,
                      onResetFilter: () => ref
                          .read(jobFilterProvider.notifier)
                          .select(JobFilter.all),
                      onRegisterInterestDistrict: () => Navigator.pushNamed(
                        context,
                        AppRoutes.profileInterestDistricts,
                      ),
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
                        padding: const EdgeInsets.only(
                          bottom: AppSizing.itemGap,
                        ),
                        child: JobCard(
                          job: job,
                          onTap: () => showJobSheet(context, job.id),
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
  const _EmptyJobs({
    required this.isFiltered,
    required this.onResetFilter,
    required this.onRegisterInterestDistrict,
  });

  final bool isFiltered;
  final VoidCallback onResetFilter;
  final VoidCallback onRegisterInterestDistrict;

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
            '관심 지역을 등록하면 해당 지역의 모집 중 공고를\n여기에서 한 번에 확인할 수 있어요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 20),
          FilledButton.tonalIcon(
            onPressed: onRegisterInterestDistrict,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('관심 지역 등록하기'),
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
