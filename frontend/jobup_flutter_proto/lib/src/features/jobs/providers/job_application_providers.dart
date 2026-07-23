import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/job_application_repository.dart';
import '../data/mock_job_application_repository.dart';
import '../models/job.dart';
import '../models/job_application.dart';

final jobApplicationRepositoryProvider = Provider<JobApplicationRepository>(
  (ref) => const MockJobApplicationRepository(),
  name: 'jobApplicationRepositoryProvider',
);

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
}
