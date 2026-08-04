import '../models/job.dart';
import '../models/job_search_filters.dart';

abstract interface class JobRepository {
  Future<List<Job>> getJobs({
    JobFilter filter = JobFilter.all,
    JobSearchFilters search = JobSearchFilters.none,
  });

  Future<Job> getJob(String id);
}
