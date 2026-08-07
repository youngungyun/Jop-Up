import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../profile/providers/certificate_providers.dart';
import 'job_application_flow.dart';
import 'job_filter_sheet.dart';
import 'providers/job_providers.dart';
import 'widgets/job_card.dart';

/// 음성 검색 버튼을 테스트에서 찾기 위한 키.
const voiceSearchButtonKey = ValueKey('home-voice-search');

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasActiveFilters =
        ref.watch(selectedJobDistrictsProvider).isNotEmpty ||
        ref.watch(selectedJobConditionIdsProvider).isNotEmpty ||
        ref.watch(selectedJobCertificationIdsProvider).isNotEmpty ||
        ref.watch(selectedJobTimeBucketsProvider).isNotEmpty ||
        ref.watch(selectedJobDatesProvider).isNotEmpty;
    // 지역 필터(클라이언트)까지 얹은 최종 목록을 본다.
    final jobsState = ref.watch(visibleJobListProvider);

    // 목록을 아래로 당기면 서버에서 다시 조회한다.
    // 다른 사용자가 공고를 올리거나 취소해도 화면이 낡은 채로 남지 않도록.
    return RefreshIndicator(
      onRefresh: () => ref.read(jobListProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSizing.pagePadding,
        children: [
          const _JobFilterControls(),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: '말로 일자리 찾아보기',
              child: FilledButton.tonalIcon(
                key: voiceSearchButtonKey,
                onPressed: () => showVoiceSheet(context),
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
                      isFiltered: hasActiveFilters,
                      onResetFilter: () => _clearAllJobFilters(ref),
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

/// 홈 상단의 필터 컨트롤. '필터' 버튼으로 카테고리별 키워드 시트를 열고,
/// 지금 켜 둔 키워드는 아래에 지울 수 있는 칩으로 보여준다.
///
/// 켠 조건은 카테고리별로 서버 검색(근무 조건→workConditionIds, 자격증→
/// certificationIds)으로 넘어가 그 조건을 모두 갖춘 공고만 남는다.
class _JobFilterControls extends ConsumerWidget {
  const _JobFilterControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final districts = ref.watch(selectedJobDistrictsProvider);
    final conditionIds = ref.watch(selectedJobConditionIdsProvider);
    final certificationIds = ref.watch(selectedJobCertificationIdsProvider);
    final timeBuckets = ref.watch(selectedJobTimeBucketsProvider);
    final dates = ref.watch(selectedJobDatesProvider);
    // 칩 이름은 카탈로그에서 찾는다. 아직 안 불러왔으면 시트를 열 때 채워지므로
    // 임시로 카테고리 이름을 보여준다.
    final conditionLabels = {
      for (final option
          in ref.watch(jobConditionCatalogProvider).value ?? const [])
        option.id: option.details,
    };
    final certificationLabels = {
      for (final item
          in ref.watch(certificateCatalogProvider).value ?? const [])
        item.id: item.name,
    };
    final total =
        districts.length +
        conditionIds.length +
        certificationIds.length +
        timeBuckets.length +
        dates.length;

    // 이 목록의 맨 위 위젯은 너비 제약이 없는(unbounded) 상태로 그려진다
    // (세로 ListView가 가로로는 무한 폭을 준다). OutlinedButton·TextButton 같은
    // 버튼은 무한 너비에서 레이아웃이 깨지지만, 칩(Chip) 계열은 견딘다. 그래서
    // 필터 진입도 버튼이 아니라 칩으로 두고, 칩들을 가로 스크롤에 흘려보낸다.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ActionChip(
            avatar: const Icon(Icons.tune, size: 18),
            label: Text(total == 0 ? '필터' : '필터 $total'),
            onPressed: () => showJobFilterSheet(context),
            backgroundColor: total == 0 ? paper : blueSoft,
            side: BorderSide(
              color: total == 0 ? const Color(0xFFC5C6D0) : blue,
            ),
            labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
            visualDensity: VisualDensity.compact,
          ),
          for (final entry in districts.entries)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ActiveFilterChip(
                label: entry.value,
                onRemoved: () => ref
                    .read(selectedJobDistrictsProvider.notifier)
                    .remove(entry.key),
              ),
            ),
          for (final id in conditionIds)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ActiveFilterChip(
                label: conditionLabels[id] ?? '근무 조건',
                onRemoved: () => ref
                    .read(selectedJobConditionIdsProvider.notifier)
                    .toggle(id),
              ),
            ),
          for (final id in certificationIds)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ActiveFilterChip(
                label: certificationLabels[id] ?? '자격증',
                onRemoved: () => ref
                    .read(selectedJobCertificationIdsProvider.notifier)
                    .toggle(id),
              ),
            ),
          for (final bucket in timeBuckets)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ActiveFilterChip(
                label: bucket.label,
                onRemoved: () => ref
                    .read(selectedJobTimeBucketsProvider.notifier)
                    .toggle(bucket),
              ),
            ),
          for (final date in dates)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _ActiveFilterChip(
                label: '${date.month}월 ${date.day}일',
                onRemoved: () =>
                    ref.read(selectedJobDatesProvider.notifier).toggle(date),
              ),
            ),
          if (total > 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ActionChip(
                label: const Text('초기화'),
                onPressed: () => _clearAllJobFilters(ref),
                backgroundColor: paper,
                side: const BorderSide(color: Color(0xFFC5C6D0)),
                labelStyle: const TextStyle(color: muted),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

/// 홈의 모든 필터(지역·근무 조건·자격증·근무 시간·날짜)를 한 번에 비운다.
void _clearAllJobFilters(WidgetRef ref) {
  ref.read(selectedJobDistrictsProvider.notifier).clear();
  ref.read(selectedJobConditionIdsProvider.notifier).clear();
  ref.read(selectedJobCertificationIdsProvider.notifier).clear();
  ref.read(selectedJobTimeBucketsProvider.notifier).clear();
  ref.read(selectedJobDatesProvider.notifier).clear();
}

/// 지금 켜 둔 필터 키워드 하나. X를 누르면 그 조건만 뺀다.
class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onRemoved});

  final String label;
  final VoidCallback onRemoved;

  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(label),
    onDeleted: onRemoved,
    backgroundColor: blueSoft,
    labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
    side: const BorderSide(color: blue),
    visualDensity: VisualDensity.compact,
  );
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
