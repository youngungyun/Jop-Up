import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../data/http_job_repository.dart';
import '../data/job_repository.dart';
import '../data/mock_job_repository.dart';
import '../models/job.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockInterestFeed) {
    return const MockJobRepository();
  }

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
