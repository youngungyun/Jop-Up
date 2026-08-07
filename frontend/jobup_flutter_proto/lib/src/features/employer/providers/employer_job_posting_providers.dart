import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../data/http_job_posting_repository.dart';
import '../data/job_posting_repository.dart';
import '../models/job_posting.dart';

/// 로그인 세션이 없을 때(테스트·미로그인)만 쓰는 폴백 고용주 id.
/// member 테이블의 실제 id와 일치해야 한다 — 다르면 공고 생성 시 FK 위반이 난다.
const _fallbackEmployerId = 1;

/// 공고 생성·"내 공고" 조회에 쓰는 employerId는 로그인한 회원의 memberId를
/// 따른다. 공고 도메인은 아직 employerId를 요청 값으로 받지만(JWT 이전),
/// 출퇴근 코드 발급은 JWT의 memberId로 소유자를 대조하므로, 하드코딩된 id를
/// 쓰면 "내가 만든 공고"인데도 QR 발급이 403으로 막힌다. 세션 memberId로
/// 맞춰 세 경로(생성·조회·대조)의 주인을 일치시킨다.
final jobPostingRepositoryProvider = Provider<JobPostingRepository>((ref) {
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  return HttpJobPostingRepository(
    apiClient: ref.watch(apiClientProvider),
    employerId: memberId ?? _fallbackEmployerId,
  );
}, name: 'jobPostingRepositoryProvider');

/// 공고별 확정 근로자 명단. 상세 화면에서 공고 id로 조회한다. 명단은 목록/상세
/// 응답에 없어 별도 호출로 가져오므로, 상세를 열 때만 자동으로 로드·해제된다.
final confirmedApplicantsProvider =
    FutureProvider.autoDispose.family<List<ConfirmedApplicant>, String>(
      (ref, jobPostingId) => ref
          .watch(jobPostingRepositoryProvider)
          .getConfirmedApplicants(jobPostingId),
      name: 'confirmedApplicantsProvider',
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

  /// 당겨서 새로고침용. RefreshIndicator가 스피너를 언제 감출지 알아야 하므로
  /// 재조회가 끝날 때까지 기다리는 Future를 돌려준다.
  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }

  Future<void> createJobPosting(JobPostingDraft draft) async {
    final repository = ref.read(jobPostingRepositoryProvider);
    final created = await repository.createJobPosting(draft);
    final current = state.value ?? const <JobPosting>[];
    state = AsyncData([created, ...current]);
  }

  Future<void> updateJobPosting(String id, JobPostingDraft draft) =>
      _transition(id, (repository) => repository.updateJobPosting(id, draft));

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
