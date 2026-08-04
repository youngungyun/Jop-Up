import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../data/http_job_repository.dart';
import '../data/job_repository.dart';
import '../models/job.dart';
import '../models/job_search_filters.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  if (memberId == null) {
    throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
  }
  return HttpJobRepository(
    apiClient: ref.watch(apiClientProvider),
    memberId: memberId,
    demoSigunguCode: config.demoJobSigunguCode,
  );
}, name: 'jobRepositoryProvider');

final jobFilterProvider = NotifierProvider<JobFilterController, JobFilter>(
  JobFilterController.new,
  name: 'jobFilterProvider',
);

final jobListProvider = AsyncNotifierProvider<JobListController, List<Job>>(
  JobListController.new,
  name: 'jobListProvider',
);

/// AI 대화로 모은 검색 조건. AI 결과 화면에서만 쓴다.
final jobSearchFiltersProvider =
    NotifierProvider<JobSearchFiltersController, JobSearchFilters>(
      JobSearchFiltersController.new,
      name: 'jobSearchFiltersProvider',
    );

/// AI가 모은 조건으로만 조회한 공고 목록.
///
/// 홈의 [jobListProvider]와 완전히 분리돼 있어서, AI 검색을 해도 홈 목록은
/// 그대로 남는다.
final aiJobListProvider =
    AsyncNotifierProvider<AiJobListController, List<Job>>(
      AiJobListController.new,
      name: 'aiJobListProvider',
    );

class AiJobListController extends AsyncNotifier<List<Job>> {
  @override
  Future<List<Job>> build() {
    final search = ref.watch(jobSearchFiltersProvider);
    final repository = ref.watch(jobRepositoryProvider);
    return repository.getJobs(search: search);
  }

  void retry() {
    ref.invalidateSelf();
  }

  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }
}

class JobSearchFiltersController extends Notifier<JobSearchFilters> {
  @override
  JobSearchFilters build() => JobSearchFilters.none;

  void apply(JobSearchFilters filters) {
    state = filters;
  }

  void clear() {
    state = JobSearchFilters.none;
  }
}

class JobFilterController extends Notifier<JobFilter> {
  @override
  JobFilter build() => JobFilter.all;

  void select(JobFilter filter) {
    state = filter;
  }
}

class JobListController extends AsyncNotifier<List<Job>> {
  @override
  Future<List<Job>> build() {
    final filter = ref.watch(jobFilterProvider);
    final repository = ref.watch(jobRepositoryProvider);
    // 홈 목록은 AI 조건을 타지 않는다. AI 결과는 전용 화면에서만 보여준다.
    return repository.getJobs(filter: filter);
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
}
