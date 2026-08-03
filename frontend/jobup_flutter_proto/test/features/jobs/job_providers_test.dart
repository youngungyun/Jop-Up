import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

void main() {
  test('필터가 바뀌면 Repository에서 공고 목록을 다시 조회한다', () async {
    final repository = _RecordingJobRepository();
    final container = ProviderContainer(
      overrides: [jobRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    final allJobs = await container.read(jobListProvider.future);
    container.read(jobFilterProvider.notifier).select(JobFilter.today);
    final todayJobs = await container.read(jobListProvider.future);

    expect(allJobs, isNotEmpty);
    expect(todayJobs, isNotEmpty);
    expect(repository.requestedFilters, [JobFilter.all, JobFilter.today]);
    expect(
      todayJobs.every((job) => job.filters.contains(JobFilter.today)),
      isTrue,
    );
  });

  test('Repository 오류를 AsyncError로 노출한다', () async {
    final container = ProviderContainer(
      overrides: [
        jobRepositoryProvider.overrideWithValue(_FailingJobRepository()),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(jobListProvider.future),
      throwsA(isA<StateError>()),
    );
    expect(container.read(jobListProvider).hasError, isTrue);
  });
}

class _RecordingJobRepository implements JobRepository {
  final requestedFilters = <JobFilter>[];
  final _delegate = const MockJobRepository();

  @override
  Future<Job> getJob(String id) => _delegate.getJob(id);

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) {
    requestedFilters.add(filter);
    return _delegate.getJobs(filter: filter);
  }
}

class _FailingJobRepository implements JobRepository {
  @override
  Future<Job> getJob(String id) {
    throw StateError('공고 상세 조회 실패');
  }

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) {
    throw StateError('공고 조회 실패');
  }
}
