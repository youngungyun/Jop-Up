import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'models/mutual_survey.dart';
import 'providers/mutual_survey_providers.dart';

/// 평가 시트를 띄우고, 제출·건너뛰기로 실제 등록되면 true를 돌려준다.
Future<bool> showMutualSurveySheet(
  BuildContext context,
  PendingSurvey pending,
) async {
  final submitted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _MutualSurveySheet(pending: pending),
  );
  return submitted ?? false;
}

class _MutualSurveySheet extends ConsumerStatefulWidget {
  const _MutualSurveySheet({required this.pending});

  final PendingSurvey pending;

  @override
  ConsumerState<_MutualSurveySheet> createState() => _MutualSurveySheetState();
}

class _MutualSurveySheetState extends ConsumerState<_MutualSurveySheet> {
  /// 문항 필드명 → 예/아니오. 아직 안 고른 문항은 없음(null).
  final Map<String, bool?> _answers = {};

  List<SurveyQuestion> get _questions => surveyQuestionsFor(widget.pending.role);

  bool get _allAnswered => _questions.every((q) => _answers[q.field] != null);

  /// 건너뛰기는 최고점 제출이므로, 확인 창에서 '예'를 받은 뒤에만 진행한다.
  Future<void> _confirmSkip() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        content: const Text('건너뛰기를 하시면 최고점으로 제출됩니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('아니오'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('예'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _submit(skipped: true);
  }

  Future<void> _submit({required bool skipped}) async {
    final controller = ref.read(surveySubmitControllerProvider.notifier);
    final ok = await controller.submit(
      role: widget.pending.role,
      attendanceRecordId: widget.pending.attendanceRecordId,
      skipped: skipped,
      answers: skipped
          ? const {}
          : {for (final q in _questions) q.field: _answers[q.field]!},
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('평가를 제출하지 못했어요. 잠시 후 다시 시도해 주세요.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitting = ref.watch(surveySubmitControllerProvider).isLoading;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSizing.pageGutter,
          right: AppSizing.pageGutter,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.pending.role.label, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              widget.pending.jobTitle,
              style: const TextStyle(color: muted),
            ),
            const SizedBox(height: 20),
            for (final question in _questions) ...[
              Text(question.text, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('예')),
                  ButtonSegment(value: false, label: Text('아니오')),
                ],
                emptySelectionAllowed: true,
                selected: _answers[question.field] == null
                    ? const {}
                    : {_answers[question.field]!},
                onSelectionChanged: submitting
                    ? null
                    : (selection) => setState(
                        () => _answers[question.field] =
                            selection.isEmpty ? null : selection.first,
                      ),
              ),
              const SizedBox(height: 20),
            ],
            FilledButton(
              onPressed: (!_allAnswered || submitting)
                  ? null
                  : () => _submit(skipped: false),
              child: submitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('평가 제출'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: submitting ? null : _confirmSkip,
              child: const Text('건너뛰기'),
            ),
          ],
        ),
      ),
    );
  }
}
