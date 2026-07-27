import '../models/worker_survey.dart';

abstract interface class WorkerSurveyRepository {
  Future<bool> hasSubmitted({
    required String postingId,
    required String applicantId,
  });

  Future<void> submit(WorkerSurveyDraft draft);
}
