import '../models/job.dart';
import '../models/job_search_filters.dart';
import 'job_repository.dart';
import 'mock_jobs.dart';

class MockJobRepository implements JobRepository {
  const MockJobRepository();

  @override
  Future<Job> getJob(String id) async {
    return jobs.firstWhere((job) => job.id == id);
  }

  @override
  Future<List<Job>> getJobs({
    JobFilter filter = JobFilter.all,
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    // 목업은 서버 검색을 흉내내지 않는다. AI 조건은 실제 API에서만 반영된다.
    return List.unmodifiable(jobs.where((job) => job.filters.contains(filter)));
  }
}
