import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_worker_survey_repository.dart';
import '../data/worker_survey_repository.dart';

final workerSurveyRepositoryProvider = Provider<WorkerSurveyRepository>(
  (ref) => MockWorkerSurveyRepository(),
  name: 'workerSurveyRepositoryProvider',
);

/// (공고, 확정자) 조합별로 평가를 이미 보냈는지 여부.
final workerSurveySubmittedProvider =
    FutureProvider.family<bool, ({String postingId, String applicantId})>((ref, key) {
      final repository = ref.watch(workerSurveyRepositoryProvider);
      return repository.hasSubmitted(
        postingId: key.postingId,
        applicantId: key.applicantId,
      );
    });
