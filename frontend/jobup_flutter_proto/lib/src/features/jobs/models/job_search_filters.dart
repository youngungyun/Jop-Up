/// `/api/job-posts/feed`에 실어 보낼 검색 조건.
///
/// AI 에이전트의 `searchDraft`에서 옮겨 담지만, jobs 기능이 ai 기능을 알 필요는
/// 없으므로 별도 모델로 둔다. 값은 서버가 준 문자열 그대로 쓴다.
class JobSearchFilters {
  const JobSearchFilters({
    this.sigunguCode,
    this.keyword,
    this.workConditionIds = const [],
    this.certificationIds = const [],
    this.workStartFrom,
    this.workStartTo,
    this.workStartTimeFrom,
    this.workStartTimeTo,
    this.summary = const [],
  });

  static const none = JobSearchFilters();

  final String? sigunguCode;
  final String? keyword;
  final List<int> workConditionIds;
  final List<int> certificationIds;

  /// ISO-8601 문자열. `From`은 포함, `To`는 제외 기준이다.
  final String? workStartFrom;
  final String? workStartTo;

  /// `HH:MM:SS`.
  final String? workStartTimeFrom;
  final String? workStartTimeTo;

  /// 어떤 조건으로 찾은 목록인지 사람이 읽을 수 있게 적은 것.
  ///
  /// 화면 표시 전용이라 [toQuery]에는 실리지 않는다. 지역명처럼 서버에는 코드를
  /// 보내고 화면에서는 사람이 읽을 이름을 보여주는 조건을 여기에 담는다.
  final List<String> summary;

  bool get isEmpty =>
      (sigunguCode == null || sigunguCode!.isEmpty) &&
      (keyword == null || keyword!.isEmpty) &&
      workConditionIds.isEmpty &&
      certificationIds.isEmpty &&
      workStartFrom == null &&
      workStartTo == null &&
      workStartTimeFrom == null &&
      workStartTimeTo == null;

  /// 값이 없는 항목은 빼고 쿼리로 만든다. 리스트는 ApiClient가
  /// `?workConditionIds=1&workConditionIds=2` 형태로 직렬화한다.
  Map<String, Object?> toQuery() => {
    if (sigunguCode != null && sigunguCode!.isNotEmpty)
      'sigunguCode': sigunguCode,
    if (keyword != null && keyword!.isNotEmpty) 'keyword': keyword,
    if (workConditionIds.isNotEmpty) 'workConditionIds': workConditionIds,
    if (certificationIds.isNotEmpty) 'certificationIds': certificationIds,
    if (workStartFrom != null) 'workStartFrom': workStartFrom,
    if (workStartTo != null) 'workStartTo': workStartTo,
    if (workStartTimeFrom != null) 'workStartTimeFrom': workStartTimeFrom,
    if (workStartTimeTo != null) 'workStartTimeTo': workStartTimeTo,
  };
}
