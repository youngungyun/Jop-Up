import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'models/worker_survey.dart';
import 'providers/worker_survey_providers.dart';

/// 근로자 평가 바텀시트를 열고, 실제로 평가가 제출됐는지(true) 건너뛰었는지
/// (false)를 돌려준다. 호출부(공고 상세 화면)가 이 값을 보고 목록 상태를
/// 갱신하거나 안내 스낵바를 띄운다.
Future<bool> showWorkerSurveySheet(
  BuildContext context, {
  required String postingId,
  required String applicantId,
  required String applicantName,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => WorkerSurveySheet(
      postingId: postingId,
      applicantId: applicantId,
      applicantName: applicantName,
    ),
  );
  return result ?? false;
}

class WorkerSurveySheet extends ConsumerStatefulWidget {
  const WorkerSurveySheet({
    super.key,
    required this.postingId,
    required this.applicantId,
    required this.applicantName,
  });

  final String postingId;
  final String applicantId;
  final String applicantName;

  @override
  ConsumerState<WorkerSurveySheet> createState() => _WorkerSurveySheetState();
}

class _WorkerSurveySheetState extends ConsumerState<WorkerSurveySheet> {
  // 응답 부담을 줄이기 위해 세 문항 모두 "예"를 기본값으로 시작하고,
  // 아니오였던 항목만 근로자가 직접 바꾸게 한다.
  bool _matchedPosting = true;
  bool _wouldRehire = true;
  bool _wasPunctual = true;
  bool _submitting = false;

  void _skip() => Navigator.pop(context, false);

  Future<void> _submit() async {
    if (_submitting) {
      debugPrint('[Survey] 제출 중복 탭 무시');
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(workerSurveyRepositoryProvider)
          .submit(
            WorkerSurveyDraft(
              postingId: widget.postingId,
              applicantId: widget.applicantId,
              matchedPosting: _matchedPosting,
              wouldRehire: _wouldRehire,
              wasPunctual: _wasPunctual,
            ),
          );
      if (!mounted) return;
      Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '근로자 평가',
                        style: TextStyle(color: blue, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${widget.applicantName}님과 함께한 근무는 어땠나요?',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '평가 건너뛰기',
                  onPressed: _submitting ? null : _skip,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              '답은 근로자에게 공개되지 않아요. 건너뛰어도 괜찮아요.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 18),
            _YesNoQuestion(
              index: 1,
              question: '공고에 적힌 조건대로 성실히 일했나요?',
              value: _matchedPosting,
              onChanged: (value) => setState(() => _matchedPosting = value),
            ),
            _YesNoQuestion(
              index: 2,
              question: '이 근로자와 다시 일하시겠어요?',
              value: _wouldRehire,
              onChanged: (value) => setState(() => _wouldRehire = value),
            ),
            _YesNoQuestion(
              index: 3,
              question: '약속된 시간에 출근했나요?',
              value: _wasPunctual,
              onChanged: (value) => setState(() => _wasPunctual = value),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('보내기'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _YesNoQuestion extends StatelessWidget {
  const _YesNoQuestion({
    required this.index,
    required this.question,
    required this.value,
    required this.onChanged,
  });

  final int index;
  final String question;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('survey-question-$index'),
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.black12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$index. $question', style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _YesNoButton(label: '예', selected: value, onTap: () => onChanged(true)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _YesNoButton(
                label: '아니오',
                selected: !value,
                onTap: () => onChanged(false),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _YesNoButton extends StatelessWidget {
  const _YesNoButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? blueSoft : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? blue : Colors.black26,
          width: selected ? 2 : 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: selected ? blue : muted,
        ),
      ),
    ),
  );
}
