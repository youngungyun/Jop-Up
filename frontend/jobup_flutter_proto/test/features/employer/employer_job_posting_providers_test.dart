import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/mock_job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/mock_job_postings.dart';
import 'package:jobup_flutter_proto/src/features/employer/models/job_posting.dart';
import 'package:jobup_flutter_proto/src/features/employer/providers/employer_job_posting_providers.dart';

void main() {
  test('내 공고 목록을 조회한다', () async {
    final container = ProviderContainer(
      overrides: [
        jobPostingRepositoryProvider.overrideWithValue(
          MockJobPostingRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    final postings = await container.read(
      employerJobPostingListProvider.future,
    );

    expect(postings.length, seedJobPostings.length);
    expect(postings.first.id, seedJobPostings.first.id);
  });

  test('Repository 오류를 AsyncError로 노출하고, retry로 다시 조회한다', () async {
    final repository = _FlakyRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(employerJobPostingListProvider.future),
      throwsA(isA<StateError>()),
    );
    expect(container.read(employerJobPostingListProvider).hasError, isTrue);

    repository.shouldFail = false;
    container.read(employerJobPostingListProvider.notifier).retry();
    final postings = await container.read(
      employerJobPostingListProvider.future,
    );

    expect(postings, isNotEmpty);
  });

  test('공고를 작성하면 목록 맨 앞에 추가된다', () async {
    final repository = _RecordingRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await container.read(employerJobPostingListProvider.future);

    await container
        .read(employerJobPostingListProvider.notifier)
        .createJobPosting(_draft());
    final postings = container
        .read(employerJobPostingListProvider)
        .requireValue;

    expect(postings.length, seedJobPostings.length + 1);
    expect(postings.first.title, '테스트 공고');
    expect(postings.first.status, JobPostingStatus.recruiting);
  });

  test('공고를 수정하면 대상 공고 내용만 갱신한다', () async {
    final repository = _RecordingRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final initial = await container.read(employerJobPostingListProvider.future);
    final targetId = initial.first.id;

    await container
        .read(employerJobPostingListProvider.notifier)
        .updateJobPosting(targetId, _draft());
    final postings = container
        .read(employerJobPostingListProvider)
        .requireValue;

    expect(_byId(postings, targetId).title, '테스트 공고');
    expect(repository.updateCalls, [targetId]);
  });

  test('마감하면 대상 공고 상태만 모집중에서 마감으로 바뀐다', () async {
    final repository = _RecordingRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final initial = await container.read(employerJobPostingListProvider.future);
    final targetId = initial.first.id;
    final otherId = initial.last.id;

    await container
        .read(employerJobPostingListProvider.notifier)
        .closeJobPosting(targetId);
    final updated = container.read(employerJobPostingListProvider).requireValue;

    expect(_byId(updated, targetId).status, JobPostingStatus.closed);
    expect(_byId(updated, otherId).status, JobPostingStatus.recruiting);
    expect(repository.closeCalls, [targetId]);
  });

  test('취소하면 상태가 취소로 바뀐다', () async {
    final repository = _RecordingRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final initial = await container.read(employerJobPostingListProvider.future);
    final targetId = initial.first.id;

    await container
        .read(employerJobPostingListProvider.notifier)
        .cancelJobPosting(targetId);
    final updated = container.read(employerJobPostingListProvider).requireValue;

    expect(_byId(updated, targetId).status, JobPostingStatus.canceled);
    expect(repository.cancelCalls, [targetId]);
  });

  test('마감 처리 중 동일 공고에 들어온 두 번째 요청은 Repository를 다시 호출하지 않는다', () async {
    final repository = _SlowCloseRepository();
    final container = ProviderContainer(
      overrides: [jobPostingRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    final initial = await container.read(employerJobPostingListProvider.future);
    final targetId = initial.first.id;
    final notifier = container.read(employerJobPostingListProvider.notifier);

    final first = notifier.closeJobPosting(targetId);
    final second = notifier.closeJobPosting(targetId);
    expect(
      repository.closeCallCount,
      1,
      reason: '두 번째 호출은 첫 호출이 끝나기 전에 가드되어야 한다',
    );

    repository.releasePendingClose();
    await Future.wait([first, second]);

    expect(repository.closeCallCount, 1);
    final updated = container.read(employerJobPostingListProvider).requireValue;
    expect(_byId(updated, targetId).status, JobPostingStatus.closed);
  });

  test('이미 마감된 공고를 다시 마감 요청하면 상태가 바뀌지 않는다', () async {
    final container = ProviderContainer(
      overrides: [
        jobPostingRepositoryProvider.overrideWithValue(
          MockJobPostingRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);
    final initial = await container.read(employerJobPostingListProvider.future);
    final targetId = initial.first.id;
    final notifier = container.read(employerJobPostingListProvider.notifier);

    await notifier.closeJobPosting(targetId);
    await notifier.closeJobPosting(targetId);

    final updated = container.read(employerJobPostingListProvider).requireValue;
    expect(_byId(updated, targetId).status, JobPostingStatus.closed);
  });
}

JobPosting _byId(List<JobPosting> postings, String id) =>
    postings.firstWhere((posting) => posting.id == id);

JobPostingDraft _draft() => JobPostingDraft(
  title: '테스트 공고',
  description: '테스트용 상세 설명',
  workStartAt: DateTime(2026, 8, 1, 10, 0),
  workEndAt: DateTime(2026, 8, 1, 14, 0),
  applicationDeadline: DateTime(2026, 7, 31, 18, 0),
  location: '테스트 장소',
  payAmount: 15000,
  capacity: 2,
);

class _FlakyRepository implements JobPostingRepository {
  final _delegate = MockJobPostingRepository();
  bool shouldFail = true;

  @override
  Future<List<JobPosting>> getMyJobPostings() async {
    if (shouldFail) throw StateError('목록 조회 실패');
    return _delegate.getMyJobPostings();
  }

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      _delegate.createJobPosting(draft);

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      _delegate.updateJobPosting(id, draft);

  @override
  Future<JobPosting> closeJobPosting(String id) =>
      _delegate.closeJobPosting(id);

  @override
  Future<JobPosting> cancelJobPosting(String id) =>
      _delegate.cancelJobPosting(id);

  @override
  Future<List<ConfirmedApplicant>> getConfirmedApplicants(String jobPostingId) =>
      _delegate.getConfirmedApplicants(jobPostingId);
}

class _RecordingRepository implements JobPostingRepository {
  final _delegate = MockJobPostingRepository();
  final closeCalls = <String>[];
  final cancelCalls = <String>[];
  final updateCalls = <String>[];

  @override
  Future<List<JobPosting>> getMyJobPostings() => _delegate.getMyJobPostings();

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      _delegate.createJobPosting(draft);

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      Future.sync(() {
        updateCalls.add(id);
        return _delegate.updateJobPosting(id, draft);
      });

  @override
  Future<JobPosting> closeJobPosting(String id) {
    closeCalls.add(id);
    return _delegate.closeJobPosting(id);
  }

  @override
  Future<JobPosting> cancelJobPosting(String id) {
    cancelCalls.add(id);
    return _delegate.cancelJobPosting(id);
  }

  @override
  Future<List<ConfirmedApplicant>> getConfirmedApplicants(String jobPostingId) =>
      _delegate.getConfirmedApplicants(jobPostingId);
}

class _SlowCloseRepository implements JobPostingRepository {
  final _delegate = MockJobPostingRepository();
  int closeCallCount = 0;
  Completer<void>? _gate;

  @override
  Future<List<JobPosting>> getMyJobPostings() => _delegate.getMyJobPostings();

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      _delegate.createJobPosting(draft);

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      _delegate.updateJobPosting(id, draft);

  @override
  Future<JobPosting> closeJobPosting(String id) async {
    closeCallCount++;
    _gate = Completer<void>();
    await _gate!.future;
    return _delegate.closeJobPosting(id);
  }

  @override
  Future<JobPosting> cancelJobPosting(String id) =>
      _delegate.cancelJobPosting(id);

  @override
  Future<List<ConfirmedApplicant>> getConfirmedApplicants(String jobPostingId) =>
      _delegate.getConfirmedApplicants(jobPostingId);

  void releasePendingClose() => _gate?.complete();
}
