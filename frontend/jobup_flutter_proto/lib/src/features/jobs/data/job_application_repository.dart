import '../models/job.dart';
import '../models/job_application.dart';

abstract interface class JobApplicationRepository {
  Future<JobApplicationOutcome> apply(Job job);

  Future<JobApplicationCancelled> cancel(String applicationId);
}
