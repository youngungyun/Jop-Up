import '../models/job.dart';
import '../models/job_application.dart';
import 'job_application_repository.dart';

class MockJobApplicationRepository implements JobApplicationRepository {
  const MockJobApplicationRepository();

  @override
  Future<JobApplicationOutcome> apply(Job job) async {
    return JobApplicationConfirmed(applicationId: 'application-${job.id}');
  }

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    return const JobApplicationCancelled();
  }
}
