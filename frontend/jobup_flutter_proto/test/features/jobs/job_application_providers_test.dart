import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_application_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_jobs.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job_application.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_application_providers.dart';

void main() {
  // 신청 성공 시 post-frame 캐시 무효화가 SchedulerBinding을 쓰므로 초기화 필요
  TestWidgetsFlutterBinding.ensureInitialized();

  test('신청 중 중복 요청을 보내지 않는다', () async {
    final repository = _DelayedApplicationRepository();
    final container = ProviderContainer(
      overrides: [
        jobApplicationRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(jobApplicationProvider.notifier);
    final firstRequest = controller.submit(jobs.first);
    final duplicateRequest = controller.submit(jobs.first);

    await duplicateRequest;
    expect(repository.applyCallCount, 1);
    expect(container.read(jobApplicationProvider).isLoading, isTrue);

    repository.completer.complete(
      const JobApplicationConfirmed(applicationId: 'application-1'),
    );
    await firstRequest;

    expect(
      container.read(jobApplicationProvider).value,
      isA<JobApplicationConfirmed>(),
    );
  });

  test('실패한 신청 요청을 같은 조건으로 재시도한다', () async {
    final repository = _RetryApplicationRepository();
    final container = ProviderContainer(
      overrides: [
        jobApplicationRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(jobApplicationProvider.notifier);
    await controller.submit(jobs.first);

    expect(container.read(jobApplicationProvider).hasError, isTrue);
    await controller.retry();

    expect(repository.applyCallCount, 2);
    expect(
      container.read(jobApplicationProvider).value,
      isA<JobApplicationConfirmed>(),
    );
  });

  test('이미 완료된 공고 신청은 다시 요청하지 않는다', () async {
    final repository = _RetryApplicationRepository();
    repository.failFirst = false;
    final container = ProviderContainer(
      overrides: [
        jobApplicationRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(jobApplicationProvider.notifier);
    await controller.submit(jobs.first);
    await controller.submit(jobs.first);

    expect(repository.applyCallCount, 1);
    expect(
      container.read(activeJobApplicationsProvider)[jobs.first.id],
      'application-1',
    );
  });
}

class _DelayedApplicationRepository implements JobApplicationRepository {
  final completer = Completer<JobApplicationOutcome>();
  var applyCallCount = 0;

  @override
  Future<JobApplicationOutcome> apply(Job job) {
    applyCallCount += 1;
    return completer.future;
  }

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    return const JobApplicationCancelled();
  }
}

class _RetryApplicationRepository implements JobApplicationRepository {
  var applyCallCount = 0;
  var failFirst = true;

  @override
  Future<JobApplicationOutcome> apply(Job job) async {
    applyCallCount += 1;
    if (failFirst && applyCallCount == 1) throw StateError('신청 실패');
    return const JobApplicationConfirmed(applicationId: 'application-1');
  }

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    return const JobApplicationCancelled();
  }
}
