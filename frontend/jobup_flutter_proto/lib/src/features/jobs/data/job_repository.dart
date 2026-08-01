import '../models/job.dart';

abstract interface class JobRepository {
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all});

  Future<Job> getJob(String id);
}
