import '../models/job.dart';
import 'job_repository.dart';
import 'mock_jobs.dart';

class MockJobRepository implements JobRepository {
  const MockJobRepository();

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async {
    return List.unmodifiable(jobs.where((job) => job.filters.contains(filter)));
  }
}
