/// 고용주가 근무를 함께한 근로자를 평가할 때 보내는 값.
///
/// 신뢰 점수 반영 여부나 최소 표본 조건은 서버가 판정한다 — 이 draft는
/// 원시 예/아니오 응답만 담고, 프론트는 어떤 집계도 하지 않는다.
class WorkerSurveyDraft {
  const WorkerSurveyDraft({
    required this.postingId,
    required this.applicantId,
    required this.matchedPosting,
    required this.wouldRehire,
    required this.wasPunctual,
  });

  final String postingId;
  final String applicantId;

  /// 공고에 적힌 조건대로 성실히 일했나요?
  final bool matchedPosting;

  /// 이 근로자와 다시 일하시겠어요?
  final bool wouldRehire;

  /// 약속된 시간에 출근했나요?
  final bool wasPunctual;
}
