import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/job_repository.dart';
import '../data/mock_job_repository.dart';
import '../models/job.dart';

final jobRepositoryProvider = Provider<JobRepository>(
  (ref) => const MockJobRepository(),
  name: 'jobRepositoryProvider',
);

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
}
