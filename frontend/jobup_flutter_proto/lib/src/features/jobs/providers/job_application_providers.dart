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
import 'job_providers.dart';
import 'waitlist_preview_providers.dart';

final jobApplicationRepositoryProvider = Provider<JobApplicationRepository>((ref) {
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
    final repository = ref.read(jobApplicationRepositoryProvider);
    _lastRequest = () => repository.apply(job);
    await _runLastRequest();
  }

  Future<void> cancel(String applicationId) async {
    final repository = ref.read(jobApplicationRepositoryProvider);
    _lastRequest = () => repository.cancel(applicationId);
    await _runLastRequest();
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

  Future<void> _runLastRequest() async {
    final request = _lastRequest;
    if (state.isLoading || request == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(request);

  }

  /// 신청·취소로 바뀐 서버 상태를 화면에 반영한다(잔여 인원·일정·대기 목록).
  /// 빌드 중 무효화를 피하려고 화면 전환 같은 사용자 조작 시점에 호출한다.
  void invalidateAffectedViews() {
    ref.invalidate(jobListProvider);
    ref.invalidate(confirmedSchedulesProvider);
    ref.invalidate(waitlistPreviewsProvider);
  }
}
