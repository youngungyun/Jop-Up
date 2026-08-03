import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../data/http_job_application_repository.dart';
import '../data/job_application_repository.dart';
import '../models/job.dart';
import '../models/job_application.dart';
import 'active_job_applications_provider.dart';
import 'job_providers.dart';
import 'waitlist_preview_providers.dart';

export 'active_job_applications_provider.dart';

final jobApplicationRepositoryProvider = Provider<JobApplicationRepository>((
  ref,
) {
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  if (memberId == null) {
    throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
  }
  return HttpJobApplicationRepository(
    apiClient: ref.watch(apiClientProvider),
    memberId: memberId,
  );
}, name: 'jobApplicationRepositoryProvider');

final jobApplicationProvider =
    AsyncNotifierProvider.autoDispose<
      JobApplicationController,
      JobApplicationOutcome?
    >(JobApplicationController.new, name: 'jobApplicationProvider');

class JobApplicationController extends AsyncNotifier<JobApplicationOutcome?> {
  String? _activeJobId;
  Future<JobApplicationOutcome> Function()? _lastRequest;

  String? get activeJobId => _activeJobId;

  @override
  FutureOr<JobApplicationOutcome?> build() => null;

  Future<void> submit(Job job) async {
    _activeJobId = job.id;
    if (ref.read(activeJobApplicationsProvider).containsKey(job.id)) {
      if (state.value is JobApplicationConfirmed ||
          state.value is JobApplicationWaitlisted) {
        return;
      }
      state = const AsyncData(
        JobApplicationUnavailable(
          reason: '이미 신청한 공고예요. 내 일정에서 확인하거나 취소할 수 있어요.',
        ),
      );
      return;
    }
    final repository = ref.read(jobApplicationRepositoryProvider);
    _lastRequest = () => repository.apply(job);
    await _runLastRequest();
    if (state.value is JobApplicationWaitlisted) {
      unawaited(_refreshWaitlistPreviews());
    }
  }

  Future<void> cancel(String applicationId) async {
    final repository = ref.read(jobApplicationRepositoryProvider);
    _lastRequest = () => repository.cancel(applicationId);
    await _runLastRequest();
    if (state.value is JobApplicationCancelled) {
      ref
          .read(activeJobApplicationsProvider.notifier)
          .removeByApplicationId(applicationId);
      unawaited(_refreshWaitlistPreviews());
    }
  }

  Future<void> retry() => _runLastRequest();

  void debugPreview(JobApplicationOutcome outcome) {
    if (!kDebugMode) return;
    state = AsyncData(outcome);
  }

  void debugPreviewError() {
    if (!kDebugMode) return;
    state = AsyncError(StateError('개발용 신청 오류 미리보기'), StackTrace.current);
  }

  void reset() {
    _activeJobId = null;
    _lastRequest = null;
    state = const AsyncData(null);
  }

  Future<void> _refreshWaitlistPreviews() async {
    try {
      await ref.read(waitlistPreviewsProvider.notifier).refresh();
    } catch (_) {
      // 신청 결과는 유지하고, 목록 화면에서 재시도할 수 있게 둔다.
    }
  }

  Future<void> _runLastRequest() async {
    final request = _lastRequest;
    if (state.isLoading || request == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(request);
    final jobId = _activeJobId;
    final applicationId = switch (state.value) {
      JobApplicationConfirmed result => result.applicationId,
      JobApplicationWaitlisted result => result.applicationId,
      _ => null,
    };
    if (jobId != null && applicationId != null) {
      ref
          .read(activeJobApplicationsProvider.notifier)
          .record(jobId: jobId, applicationId: applicationId);
    }
  }

  /// 신청·취소로 바뀐 서버 상태를 화면에 반영한다(잔여 인원·일정·대기 목록).
  /// 빌드 중 무효화를 피하려고 화면 전환 같은 사용자 조작 시점에 호출한다.
  void invalidateAffectedViews() {
    ref.invalidate(jobListProvider);
    ref.invalidate(confirmedSchedulesProvider);
    ref.invalidate(waitlistPreviewsProvider);
  }
}
