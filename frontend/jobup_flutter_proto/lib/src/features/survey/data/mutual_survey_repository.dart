import '../models/mutual_survey.dart';

/// 퇴근 후 상호 평가(평가 대기 목록 + 제출) 저장소.
abstract interface class MutualSurveyRepository {
  /// 내가 아직 작성하지 않은 평가 대기 설문 목록.
  Future<List<PendingSurvey>> getPending();

  /// 설문 제출. [skipped]가 true면 서버가 모든 문항을 최고점으로 처리하므로
  /// [answers]는 무시된다. false면 [answers]는 문항 필드명→예/아니오다.
  Future<void> submit({
    required SurveyRole role,
    required int attendanceRecordId,
    required bool skipped,
    Map<String, bool> answers = const {},
  });
}
