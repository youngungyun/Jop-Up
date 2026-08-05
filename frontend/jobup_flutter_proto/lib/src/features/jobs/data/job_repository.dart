import '../models/job.dart';
import '../models/job_search_filters.dart';

abstract interface class JobRepository {
  /// [filters]에 담긴 조건을 모두(AND) 만족하는 공고만 돌려준다. 비어 있으면
  /// 전체 공고. `JobFilter.all`은 '전체'를 뜻하는 화면용 값이라 여기 담지 않는다.
  Future<List<Job>> getJobs({
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  });

  Future<Job> getJob(String id);
}
