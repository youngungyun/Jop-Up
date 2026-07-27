import 'package:flutter/foundation.dart';

import '../models/worker_survey.dart';
import 'worker_survey_repository.dart';

class MockWorkerSurveyRepository implements WorkerSurveyRepository {
  final Set<String> _submittedKeys = {};

  String _key(String postingId, String applicantId) => '$postingId:$applicantId';

  @override
  Future<bool> hasSubmitted({
    required String postingId,
    required String applicantId,
  }) async {
    return _submittedKeys.contains(_key(postingId, applicantId));
  }

  @override
  Future<void> submit(WorkerSurveyDraft draft) async {
    final key = _key(draft.postingId, draft.applicantId);
    debugPrint(
      '[Survey] 평가 제출: $key / 조건일치 ${draft.matchedPosting} / '
      '재고용의향 ${draft.wouldRehire} / 시간준수 ${draft.wasPunctual}',
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    if (_submittedKeys.contains(key)) {
      // 이미 제출된 평가는 다시 반영하지 않는다 — 공고 마감의 멱등 처리와 같은 원칙.
      debugPrint('[Survey] 이미 제출된 평가라 무시함: $key');
      return;
    }
    _submittedKeys.add(key);
    debugPrint('[Survey] 평가 제출 완료: $key');
  }
}
