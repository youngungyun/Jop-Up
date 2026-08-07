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
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    // 목업은 서버 검색을 흉내내지 않는다. AI 조건은 실제 API에서만 반영된다.
    // 고른 조건을 모두 만족하는 공고만 남긴다(AND). 비어 있으면 전체.
    return List.unmodifiable(
      jobs.where(
        (job) => filters.every((filter) => job.filters.contains(filter)),
      ),
    );
  }
}
