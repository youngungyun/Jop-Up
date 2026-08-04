import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_mutual_survey_repository.dart';
import '../data/mutual_survey_repository.dart';
import '../models/mutual_survey.dart';

/// 기본값은 실제 백엔드 연동. 위젯 테스트·오프라인 확인은 이 Provider를 Mock으로 override한다.
final mutualSurveyRepositoryProvider = Provider<MutualSurveyRepository>(
  (ref) => HttpMutualSurveyRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'mutualSurveyRepositoryProvider',
);

/// 내가 아직 작성하지 않은 평가 대기 설문 목록.
final pendingSurveysProvider = FutureProvider.autoDispose<List<PendingSurvey>>(
  (ref) => ref.watch(mutualSurveyRepositoryProvider).getPending(),
  name: 'pendingSurveysProvider',
);

final surveySubmitControllerProvider =
    AsyncNotifierProvider.autoDispose<SurveySubmitController, void>(
      SurveySubmitController.new,
      name: 'surveySubmitControllerProvider',
    );

class SurveySubmitController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// 설문을 제출하고 성공하면 대기 목록을 갱신한다. 성공 여부를 돌려줘 화면이
  /// 시트를 닫을지 결정한다.
  Future<bool> submit({
    required SurveyRole role,
    required int attendanceRecordId,
    required bool skipped,
    Map<String, bool> answers = const {},
  }) async {
    if (state.isLoading) return false;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(mutualSurveyRepositoryProvider).submit(
        role: role,
        attendanceRecordId: attendanceRecordId,
        skipped: skipped,
        answers: answers,
      );
      ref.invalidate(pendingSurveysProvider);
    });
    return !state.hasError;
  }
}
