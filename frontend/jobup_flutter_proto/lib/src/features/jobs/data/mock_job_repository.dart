import '../models/job.dart';
import 'job_repository.dart';
import 'mock_jobs.dart';

class MockJobRepository implements JobRepository {
  const MockJobRepository();

  @override
  Future<Job> getJob(String id) async {
    return jobs.firstWhere((job) => job.id == id);
  }

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async {
    return List.unmodifiable(jobs.where((job) => job.filters.contains(filter)));
  }
}
