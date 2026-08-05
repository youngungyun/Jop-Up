import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'models/job_posting.dart';
import 'providers/employer_job_posting_providers.dart';

/// 공고 등록 전 확인 화면. 등록 버튼을 누르면 Mock Repository에 실제로
/// 반영되므로, 두 번 눌러도 두 건이 생기지 않도록 처리 중에는 버튼을 잠근다.
class JobPostingReviewPage extends ConsumerStatefulWidget {
  const JobPostingReviewPage({super.key, required this.draft, this.postingId});

  final JobPostingDraft draft;
  final String? postingId;

  @override
  ConsumerState<JobPostingReviewPage> createState() =>
      _JobPostingReviewPageState();
}

class _JobPostingReviewPageState extends ConsumerState<JobPostingReviewPage> {
  bool _submitting = false;
  bool _created = false;
  String? _errorMessage;

  Future<void> _confirm() async {
    if (_submitting) {
      debugPrint('[Employer] 공고 저장 중복 탭 무시');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final controller = ref.read(employerJobPostingListProvider.notifier);
      if (widget.postingId case final id?) {
        await controller.updateJobPosting(id, widget.draft);
      } else {
        await controller.createJobPosting(widget.draft);
      }
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _created = true;
      });
    } catch (error) {
      debugPrint('[Employer] 공고 저장 실패: $error');
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = '공고 저장에 실패했어요. 다시 시도해 주세요.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_created) {
      return _JobPostingSavedSuccess(
        draft: widget.draft,
        isUpdate: widget.postingId != null,
      );
    }

    final draft = widget.draft;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.postingId == null ? '등록 전 확인' : '수정 전 확인'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.postingId == null ? '이 내용으로 등록할까요?' : '이 내용으로 수정할까요?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      draft.description,
                      style: const TextStyle(color: muted),
                    ),
                    const Divider(height: 28),
                    InfoRow(
                      '일시',
                      _DraftFormat.workRange(
                        draft.workStartAt,
                        draft.workEndAt,
                      ),
                    ),
                    InfoRow(
                      '모집 마감',
                      _DraftFormat.workAt(draft.applicationDeadline),
                    ),
                    InfoRow('장소', draft.location),
                    InfoRow(
                      '급여',
                      '${draft.payType.label} ${_DraftFormat.withComma(draft.payAmount)}원',
                    ),
                    InfoRow('정원', '${draft.capacity}명'),
                    if (draft.requiredQualification != null)
                      InfoRow('자격 조건', draft.requiredQualification!),
                    if (draft.minTrustScore != null)
                      InfoRow('신뢰 점수 하한', '${draft.minTrustScore}점 이상'),
                  ],
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                style: const TextStyle(color: Color(0xFFBA1A1A)),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _submitting ? null : _confirm,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(widget.postingId == null ? '이대로 등록하기' : '이대로 수정하기'),
            ),
            TextButton(
              onPressed: _submitting ? null : () => Navigator.pop(context),
              child: const Text('돌아가서 수정하기'),
            ),
          ],
        ),
      ),
    );
  }
}

class _JobPostingSavedSuccess extends StatelessWidget {
  const _JobPostingSavedSuccess({required this.draft, required this.isUpdate});

  final JobPostingDraft draft;
  final bool isUpdate;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Spacer(),
            CircleAvatar(
              radius: 42,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Icon(Icons.check, size: 48, color: Colors.white),
            ),
            const SizedBox(height: 20),
            Text(
              isUpdate ? '공고를 수정했어요!' : '공고가 등록됐어요!',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(
              isUpdate
                  ? '${draft.title}\n수정한 내용을 내 공고 목록에 반영했어요.'
                  : '${draft.title}\n지원자가 확정되면 내 공고 목록에서 확인할 수 있어요.',
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('내 공고 목록으로'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    ),
  );
}

abstract final class _DraftFormat {
  static String withComma(int value) => value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );

  static String _time(DateTime dateTime) {
    final period = dateTime.hour < 12 ? '오전' : '오후';
    final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$period $hour12:$minute';
  }

  static String _dateTime(DateTime dateTime) =>
      '${dateTime.year}년 ${dateTime.month}월 ${dateTime.day}일 ${_time(dateTime)}';

  static String workAt(DateTime dateTime) => _dateTime(dateTime);

  static String workRange(DateTime start, DateTime end) {
    final sameDay =
        start.year == end.year &&
        start.month == end.month &&
        start.day == end.day;
    final endLabel = sameDay ? _time(end) : _dateTime(end);
    return '${_dateTime(start)} ~ $endLabel';
  }
}
