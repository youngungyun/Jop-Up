import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/survey/data/mock_worker_survey_repository.dart';
import 'package:jobup_flutter_proto/src/features/survey/models/worker_survey.dart';
import 'package:jobup_flutter_proto/src/features/survey/providers/worker_survey_providers.dart';

WorkerSurveyDraft _draft({
  String postingId = 'posting-1',
  String applicantId = 'applicant-1',
  bool matchedPosting = true,
  bool wouldRehire = true,
  bool wasPunctual = true,
}) => WorkerSurveyDraft(
  postingId: postingId,
  applicantId: applicantId,
  matchedPosting: matchedPosting,
  wouldRehire: wouldRehire,
  wasPunctual: wasPunctual,
);

void main() {
  group('MockWorkerSurveyRepository', () {
    test('제출 전에는 hasSubmitted가 false다', () async {
      final repository = MockWorkerSurveyRepository();
      final submitted = await repository.hasSubmitted(
        postingId: 'posting-1',
        applicantId: 'applicant-1',
      );
      expect(submitted, isFalse);
    });

    test('제출 후에는 hasSubmitted가 true로 바뀐다', () async {
      final repository = MockWorkerSurveyRepository();
      await repository.submit(_draft(wouldRehire: false));

      final submitted = await repository.hasSubmitted(
        postingId: 'posting-1',
        applicantId: 'applicant-1',
      );
      expect(submitted, isTrue);
    });

    test('다른 (공고, 확정자) 조합은 서로 영향을 주지 않는다', () async {
      final repository = MockWorkerSurveyRepository();
      await repository.submit(_draft());

      expect(
        await repository.hasSubmitted(postingId: 'posting-1', applicantId: 'applicant-2'),
        isFalse,
      );
      expect(
        await repository.hasSubmitted(postingId: 'posting-2', applicantId: 'applicant-1'),
        isFalse,
      );
    });

    test('이미 제출된 조합에 다시 제출해도 예외 없이 상태가 유지된다', () async {
      final repository = MockWorkerSurveyRepository();
      final draft = _draft();

      await repository.submit(draft);
      await repository.submit(draft);

      expect(
        await repository.hasSubmitted(postingId: 'posting-1', applicantId: 'applicant-1'),
        isTrue,
      );
    });
  });

  test('workerSurveySubmittedProvider는 Repository의 hasSubmitted를 그대로 반영한다', () async {
    final repository = MockWorkerSurveyRepository();
    final container = ProviderContainer(
      overrides: [workerSurveyRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);

    const key = (postingId: 'posting-1', applicantId: 'applicant-1');
    expect(await container.read(workerSurveySubmittedProvider(key).future), isFalse);

    await repository.submit(_draft());
    container.invalidate(workerSurveySubmittedProvider(key));

    expect(await container.read(workerSurveySubmittedProvider(key).future), isTrue);
  });
}
