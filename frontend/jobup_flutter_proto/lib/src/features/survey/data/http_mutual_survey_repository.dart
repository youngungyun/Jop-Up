import '../../../core/network/api_client.dart';
import '../models/mutual_survey.dart';
import 'mutual_survey_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 상호 평가 저장소.
///
/// - 평가 대기: `GET /api/survey/pending`
/// - 근로자 설문: `POST /api/survey/worker`
/// - 구인자 설문: `POST /api/survey/employer`
///   두 제출 모두 `{ attendanceRecordId, skipped, ...문항 }`을 보낸다.
class HttpMutualSurveyRepository implements MutualSurveyRepository {
  const HttpMutualSurveyRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<PendingSurvey>> getPending() async {
    final response = await apiClient.get('/api/survey/pending');
    final data = response.data;
    if (data is! List<Object?>) return const [];
    return data
        .whereType<Map<String, Object?>>()
        .map(PendingSurvey.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> submit({
    required SurveyRole role,
    required int attendanceRecordId,
    required bool skipped,
    Map<String, bool> answers = const {},
  }) async {
    final path = switch (role) {
      SurveyRole.worker => '/api/survey/worker',
      SurveyRole.employer => '/api/survey/employer',
    };
    await apiClient.post(
      path,
      body: {
        'attendanceRecordId': attendanceRecordId,
        'skipped': skipped,
        // 건너뛰기면 문항을 싣지 않는다 — 서버가 모두 최고점으로 채운다.
        if (!skipped) ...answers,
      },
    );
  }
}
