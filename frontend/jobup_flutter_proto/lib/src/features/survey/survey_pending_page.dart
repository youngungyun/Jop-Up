import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'models/mutual_survey.dart';
import 'mutual_survey_sheet.dart';
import 'providers/mutual_survey_providers.dart';

/// 퇴근 후 아직 작성하지 않은 상호 평가를 모아 보여주고, 각 항목을 평가할 수 있는 화면.
/// 설문 요청 알림을 탭하면 이 화면으로 온다.
class SurveyPendingPage extends ConsumerWidget {
  const SurveyPendingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingState = ref.watch(pendingSurveysProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('평가 대기')),
      body: SafeArea(
        child: pendingState.when(
          data: (surveys) => surveys.isEmpty
              ? const _EmptyState()
              : RefreshIndicator(
                  onRefresh: () async => ref.refresh(pendingSurveysProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSizing.pageGutter),
                    itemCount: surveys.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, index) => _SurveyCard(pending: surveys[index]),
                  ),
                ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ErrorState(
            onRetry: () => ref.invalidate(pendingSurveysProvider),
          ),
        ),
      ),
    );
  }
}

class _SurveyCard extends StatelessWidget {
  const _SurveyCard({required this.pending});

  final PendingSurvey pending;

  @override
  Widget build(BuildContext context) {
    final deadline = pending.deadline;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFEAF1FF),
          child: Icon(Icons.rate_review_outlined, color: blue),
        ),
        title: Text(
          pending.jobTitle,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pending.role.label, style: const TextStyle(color: muted)),
            if (deadline != null)
              Text(
                '${_formatDeadline(deadline)}까지 평가해 주세요',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => showMutualSurveySheet(context, pending),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return ListView(
      // 당겨서 새로고침이 가능하도록 스크롤 가능하게 둔다.
      children: const [
        SizedBox(height: 120),
        Icon(Icons.check_circle_outline, size: 56, color: muted),
        SizedBox(height: 16),
        Center(child: Text('평가할 근무가 없어요', style: TextStyle(color: muted))),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('평가 목록을 불러오지 못했어요.'),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    );
  }
}

String _formatDeadline(DateTime deadline) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${deadline.month}월 ${deadline.day}일 ${two(deadline.hour)}:${two(deadline.minute)}';
}
