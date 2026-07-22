import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/job_posting_repository.dart';
import '../data/mock_job_posting_repository.dart';
import '../models/job_posting.dart';

final jobPostingRepositoryProvider = Provider<JobPostingRepository>(
  (ref) => MockJobPostingRepository(),
  name: 'jobPostingRepositoryProvider',
);

/// 마감/취소가 진행 중인 공고 id 집합. 별도 Provider로 분리해 두면
/// 상세 화면이 "처리 중" 상태만 가볍게 watch해서 버튼을 비활성화할 수 있고,
/// 중복 탭 가드를 목록 상태 갱신과 분리해 테스트하기 쉽다.
final employerPendingActionIdsProvider =
    NotifierProvider<PendingActionIdsController, Set<String>>(
      PendingActionIdsController.new,
      name: 'employerPendingActionIdsProvider',
    );

class PendingActionIdsController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  bool isPending(String id) => state.contains(id);

  void add(String id) => state = {...state, id};

  void remove(String id) => state = {...state}..remove(id);
}

final employerJobPostingListProvider =
    AsyncNotifierProvider<EmployerJobPostingListController, List<JobPosting>>(
      EmployerJobPostingListController.new,
      name: 'employerJobPostingListProvider',
    );

class EmployerJobPostingListController extends AsyncNotifier<List<JobPosting>> {
  @override
  Future<List<JobPosting>> build() {
    final repository = ref.watch(jobPostingRepositoryProvider);
    return repository.getMyJobPostings();
  }

  void retry() {
    ref.invalidateSelf();
  }

  Future<void> createJobPosting(JobPostingDraft draft) async {
    final repository = ref.read(jobPostingRepositoryProvider);
    final created = await repository.createJobPosting(draft);
    final current = state.value ?? const <JobPosting>[];
    state = AsyncData([created, ...current]);
  }

  Future<void> closeJobPosting(String id) =>
      _transition(id, (repository) => repository.closeJobPosting(id));

  Future<void> cancelJobPosting(String id) =>
      _transition(id, (repository) => repository.cancelJobPosting(id));

  /// 같은 id에 대한 마감/취소 요청이 이미 진행 중이면 새 요청을 무시한다.
  /// 버튼은 [employerPendingActionIdsProvider]를 보고 비활성화되지만,
  /// 위젯 rebuild 타이밍과 무관하게 항상 안전하도록 컨트롤러에서도 가드한다.
  Future<void> _transition(
    String id,
    Future<JobPosting> Function(JobPostingRepository repository) action,
  ) async {
    final pending = ref.read(employerPendingActionIdsProvider.notifier);
    if (ref.read(employerPendingActionIdsProvider).contains(id)) {
      debugPrint('[Employer] 중복 요청 무시: $id 는 이미 처리 중');
      return;
    }
    pending.add(id);
    try {
      final repository = ref.read(jobPostingRepositoryProvider);
      final updated = await action(repository);
      final current = state.value ?? const <JobPosting>[];
      state = AsyncData([
        for (final posting in current)
          if (posting.id == updated.id) updated else posting,
      ]);
    } finally {
      pending.remove(id);
    }
  }
}
