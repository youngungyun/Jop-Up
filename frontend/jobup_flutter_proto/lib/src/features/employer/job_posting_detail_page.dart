import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../attendance/employer_qr_display_page.dart';
import '../survey/providers/worker_survey_providers.dart';
import '../survey/worker_survey_sheet.dart';
import 'job_posting_form_page.dart';
import 'models/job_posting.dart';
import 'providers/employer_job_posting_providers.dart';

/// 공고 상세 + 확정자 명단 + 마감/취소.
///
/// posting 객체가 아니라 id만 받는다 — 마감/취소로 목록 provider의 상태가
/// 바뀌면 이 화면도 항상 최신 값을 그대로 반영해야 하기 때문이다.
class JobPostingDetailPage extends ConsumerWidget {
  const JobPostingDetailPage({super.key, required this.postingId});

  final String postingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postingsState = ref.watch(employerJobPostingListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('공고 상세')),
      body: SafeArea(
        child: postingsState.when(
          data: (postings) {
            final posting = _findById(postings, postingId);
            if (posting == null) {
              return const Center(child: Text('공고를 찾을 수 없어요.'));
            }
            return _DetailBody(posting: posting);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('공고 정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(employerJobPostingListProvider.notifier).retry(),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

JobPosting? _findById(List<JobPosting> postings, String id) {
  for (final posting in postings) {
    if (posting.id == id) return posting;
  }
  return null;
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.posting});

  final JobPosting posting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPending = ref.watch(
      employerPendingActionIdsProvider.select(
        (ids) => ids.contains(posting.id),
      ),
    );
    // 서버 취소 규칙과 동일한 기준(근무 시작 전까지만). 최종 판정은 어차피 서버가 한다.
    final workStarted = !DateTime.now().isBefore(posting.workStartAt);
    final canAct = posting.status.isCancelable && !workStarted && !isPending;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                posting.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            StatusChip(posting.status.label),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(posting.description),
                const Divider(height: 28),
                InfoRow('일시', posting.workTimeRangeLabel),
                InfoRow('장소', posting.location),
                InfoRow('급여', posting.payLabel),
                InfoRow('정원', posting.capacityLabel),
                if (posting.requiredQualification != null)
                  InfoRow('자격 조건', posting.requiredQualification!),
                if (posting.minTrustScore != null)
                  InfoRow('신뢰 점수 하한', '${posting.minTrustScore}점 이상'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        SectionTitle(
          kicker: '확정자',
          title: '확정자 명단 (${posting.confirmedCount}명)',
        ),
        const SizedBox(height: 12),
        // 명단은 목록/상세 응답에 없어 별도로 불러온다. 확정 인원 수는 이미
        // posting에 있으므로, 명단을 불러오는 동안에는 로딩만 보여준다.
        ref
            .watch(confirmedApplicantsProvider(posting.id))
            .when(
              data: (applicants) => applicants.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        '아직 확정된 근로자가 없어요.',
                        style: TextStyle(color: muted),
                      ),
                    )
                  : Column(
                      children: [
                        for (final applicant in applicants)
                          _ConfirmedApplicantTile(
                            postingId: posting.id,
                            applicant: applicant,
                          ),
                      ],
                    ),
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, stackTrace) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('확정자 명단을 불러오지 못했어요.', style: TextStyle(color: muted)),
              ),
            ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EmployerQrDisplayPage(
                postingId: posting.id,
                postingTitle: posting.title,
              ),
            ),
          ),
          icon: const Icon(Icons.qr_code_2),
          label: const Text('출퇴근 QR 표시'),
        ),
        const SizedBox(height: 28),
        if (posting.canEdit) ...[
          OutlinedButton.icon(
            onPressed: isPending
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          JobPostingFormPage(initialPosting: posting),
                    ),
                  ),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('공고 수정'),
          ),
          const SizedBox(height: 8),
        ],
        // 마감 버튼은 두지 않는다. 공고 등록 시 정한 모집 마감기한에 서버가 자동으로 마감한다.
        // 취소는 마감된 뒤에도 근무 시작 전까지 가능하다.
        if (!posting.status.isCancelable)
          const Text('취소된 공고예요.', style: TextStyle(color: muted))
        else if (workStarted)
          // 누를 수 없는 행동은 버튼 대신 사유를 보여준다.
          const Text('근무가 시작된 공고는 취소할 수 없어요.', style: TextStyle(color: muted))
        else
          TextButton(
            onPressed: canAct ? () => _handleCancel(context, ref) : null,
            child: isPending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    '공고 취소',
                    style: TextStyle(color: Color(0xFFBA1A1A)),
                  ),
          ),
      ],
    );
  }

  Future<void> _handleCancel(BuildContext context, WidgetRef ref) async {
    final confirmed = await _confirmDialog(
      context,
      title: '공고를 취소할까요?',
      message: '취소하면 이 공고는 다시 모집할 수 없어요. 확정자에게 안내가 나가요.',
    );
    if (!confirmed) return;
    try {
      await ref
          .read(employerJobPostingListProvider.notifier)
          .cancelJobPosting(posting.id);
      if (context.mounted) showAppSnackBar(context, '공고를 취소했어요.');
    } on ApiException catch (e) {
      // 화면 조건과 서버 판정이 어긋날 수 있다(띄워둔 사이 시간 경과 등).
      // 서버가 보낸 사유를 그대로 보여준다 — 문구의 출처를 서버 한 곳으로 유지.
      if (context.mounted) showAppSnackBar(context, e.message);
    } catch (_) {
      if (context.mounted) {
        showAppSnackBar(context, '요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.');
      }
    }
  }
}

class _ConfirmedApplicantTile extends ConsumerWidget {
  const _ConfirmedApplicantTile({
    required this.postingId,
    required this.applicant,
  });

  final String postingId;
  final ConfirmedApplicant applicant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surveyKey = (postingId: postingId, applicantId: applicant.id);
    final submittedState = ref.watch(workerSurveySubmittedProvider(surveyKey));

    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text(applicant.name),
        subtitle: Text('확정 ${_formatConfirmedAt(applicant.confirmedAt)}'),
        trailing: submittedState.when(
          data: (submitted) => submitted
              ? const Chip(
                  label: Text('평가 완료'),
                  avatar: Icon(Icons.check, size: 16),
                )
              : TextButton(
                  onPressed: () async {
                    final submitted = await showWorkerSurveySheet(
                      context,
                      postingId: postingId,
                      applicantId: applicant.id,
                      applicantName: applicant.name,
                    );
                    if (!context.mounted || !submitted) return;
                    ref.invalidate(workerSurveySubmittedProvider(surveyKey));
                    showAppSnackBar(context, '평가를 보냈어요.');
                  },
                  child: const Text('평가하기'),
                ),
          loading: () => const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          error: (error, stackTrace) =>
              const Icon(Icons.error_outline, color: muted),
        ),
      ),
    );
  }
}

Future<bool> _confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('아니요'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('네, 진행할게요'),
        ),
      ],
    ),
  );
  return result ?? false;
}

String _formatConfirmedAt(DateTime dateTime) =>
    '${dateTime.month}월 ${dateTime.day}일 ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
