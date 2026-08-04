import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'job_application_flow.dart';
import 'providers/job_providers.dart';
import 'widgets/job_card.dart';

/// AI 대화로 모은 조건으로만 조회한 공고 목록.
///
/// 사용자가 직접 눌러서 올 수 있는 입구는 없다. 대화가 끝나
/// `nextAction`이 `SHOW_JOB_RESULTS`가 됐을 때만 밀어 올린다.
class AiJobResultsPage extends ConsumerWidget {
  const AiJobResultsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsState = ref.watch(aiJobListProvider);
    final conditions = ref.watch(
      jobSearchFiltersProvider.select((filters) => filters.summary),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('말씀하신 조건으로 찾았어요')),
      body: RefreshIndicator(
        onRefresh: () => ref.read(aiJobListProvider.notifier).refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: AppSizing.pagePadding,
          children: [
            if (conditions.isNotEmpty) ...[
              _Conditions(conditions: conditions),
              const SizedBox(height: AppSizing.itemGap),
            ],
            ...jobsState.when(
              data: (jobs) => jobs.isEmpty
                  ? [const _NoResults()]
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
              loading: () => const [
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (error, stackTrace) => [
                _LoadFailed(
                  onRetry: () => ref.read(aiJobListProvider.notifier).retry(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 어떤 조건으로 찾은 목록인지 알려준다. 사용자가 말한 내용이 제대로 반영됐는지
/// 확인할 수 있어야 결과를 믿을 수 있다.
class _Conditions extends StatelessWidget {
  const _Conditions({required this.conditions});

  final List<String> conditions;

  @override
  Widget build(BuildContext context) => Card(
    color: blueSoft,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: conditions
            .map(
              (condition) => Chip(
                label: Text(condition),
                backgroundColor: paper,
                labelStyle: const TextStyle(
                  color: ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                side: const BorderSide(color: blue),
              ),
            )
            .toList(growable: false),
      ),
    ),
  );
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const Text(
          '조건에 맞는 일자리가 아직 없어요.',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          '조건을 바꿔서 다시 말씀해 보세요.',
          style: TextStyle(fontSize: 17, height: 1.4),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: () {
              Navigator.pop(context);
              showVoiceSheet(context);
            },
            icon: const Icon(Icons.mic_outlined),
            label: const Text('다시 말하기'),
          ),
        ),
      ],
    ),
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const Text(
          '일자리를 불러오지 못했어요.',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: onRetry, child: const Text('다시 시도')),
        ),
      ],
    ),
  );
}
