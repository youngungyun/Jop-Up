/// 근로자들이 남긴 구인자 평가 집계. `GET /api/survey/employer/{employerId}/summary`
///
/// 서버는 건수만 주고 비율은 여기서 만든다(`WorkCountSummaryMetric`과 같은 방식).
/// 건너뛰거나 응답하지 않은 설문도 최고점으로 채워져 집계에 들어가므로, 분모는
/// "응답한 사람 수"가 아니라 그 구인자와 함께한 근무 건수다.
class EmployerReviewSummary {
  const EmployerReviewSummary({
    required this.reviewCount,
    required this.jobMatchedPostingCount,
    required this.finishedOnTimeCount,
    required this.wasFriendlyCount,
  });

  factory EmployerReviewSummary.fromJson(Map<String, Object?> json) =>
      EmployerReviewSummary(
        reviewCount: _count(json['reviewCount']),
        jobMatchedPostingCount: _count(json['jobMatchedPostingCount']),
        finishedOnTimeCount: _count(json['finishedOnTimeCount']),
        wasFriendlyCount: _count(json['wasFriendlyCount']),
      );

  final int reviewCount;
  final int jobMatchedPostingCount;
  final int finishedOnTimeCount;
  final int wasFriendlyCount;

  bool get hasReviews => reviewCount > 0;

  /// 몇 번의 근무를 근거로 한 수치인지. 비율만 보면 한 번 일한 곳과 스무 번
  /// 일한 곳이 똑같이 100%로 보여서, 숫자를 얼마나 믿을지 판단할 수 없다.
  String get basisLabel => '근무 $reviewCount번 기준';

  List<EmployerReviewItem> get items => [
    EmployerReviewItem('공고 내용과 실제 일이 같았어요', _percent(jobMatchedPostingCount)),
    EmployerReviewItem('제시간에 끝났어요', _percent(finishedOnTimeCount)),
    EmployerReviewItem('친절했어요', _percent(wasFriendlyCount)),
  ];

  int _percent(int count) =>
      reviewCount <= 0 ? 0 : (count * 100 / reviewCount).round();

  static int _count(Object? value) => (value as num?)?.toInt() ?? 0;
}

class EmployerReviewItem {
  const EmployerReviewItem(this.label, this.percent);

  final String label;
  final int percent;

  String get percentLabel => '$percent%';
}
