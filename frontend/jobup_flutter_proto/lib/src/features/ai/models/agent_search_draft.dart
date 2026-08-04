/// AI 에이전트가 대화 중 누적한 공고 검색 조건.
///
/// 프론트는 이 객체를 **읽기만 하고 그대로 왕복**시킨다. 서버는 "이번 메시지에서
/// 언급한 것만 갱신"하는 방식이라 프론트가 값을 덧붙이거나 지우면 다음 LLM 호출이
/// 꼬인다. 특히 [unrestrictedFields]를 비우고 보내면 서버가 "다시 물어봐야 하는
/// 조건"으로 착각한다.
///
/// 날짜·시간은 파싱하지 않고 String으로 들고 있는다. 서버가 타임존 없는
/// LocalDateTime을 쓰기 때문에 DateTime.parse → toIso8601String()으로 왕복하면
/// 서버가 보낸 값과 미묘하게 달라진다.
class AgentSearchDraft {
  const AgentSearchDraft({
    this.districtName,
    this.sigunguCode,
    this.jobKeywords = const [],
    this.workTime,
    this.workStartFrom,
    this.workStartTo,
    this.workStartTimeFrom,
    this.workStartTimeTo,
    this.preferredConditions = const [],
    this.workConditionIds = const [],
    this.certificationIds = const [],
    this.unrestrictedFields = const [],
  });

  factory AgentSearchDraft.fromJson(Map<String, Object?> json) =>
      AgentSearchDraft(
        districtName: json['districtName'] as String?,
        sigunguCode: json['sigunguCode'] as String?,
        jobKeywords: _stringList(json['jobKeywords']),
        workTime: json['workTime'] as String?,
        workStartFrom: json['workStartFrom'] as String?,
        workStartTo: json['workStartTo'] as String?,
        workStartTimeFrom: json['workStartTimeFrom'] as String?,
        workStartTimeTo: json['workStartTimeTo'] as String?,
        preferredConditions: _stringList(json['preferredConditions']),
        workConditionIds: _intList(json['workConditionIds']),
        certificationIds: _intList(json['certificationIds']),
        unrestrictedFields: _stringList(json['unrestrictedFields']),
      );

  static const empty = AgentSearchDraft();

  final String? districtName;
  final String? sigunguCode;
  final List<String> jobKeywords;
  final String? workTime;

  /// 근무 시작 가능 기간. ISO-8601 문자열, `From`은 포함 `To`는 제외 기준이다.
  final String? workStartFrom;
  final String? workStartTo;

  /// 하루 중 근무 가능 시간대. `HH:MM:SS`.
  final String? workStartTimeFrom;
  final String? workStartTimeTo;

  final List<String> preferredConditions;
  final List<int> workConditionIds;
  final List<int> certificationIds;

  /// 사용자가 "상관없다"고 답해 재질문하지 않을 필드명.
  final List<String> unrestrictedFields;

  Map<String, Object?> toJson() => {
    'districtName': districtName,
    'sigunguCode': sigunguCode,
    'jobKeywords': jobKeywords,
    'workTime': workTime,
    'workStartFrom': workStartFrom,
    'workStartTo': workStartTo,
    'workStartTimeFrom': workStartTimeFrom,
    'workStartTimeTo': workStartTimeTo,
    'preferredConditions': preferredConditions,
    'workConditionIds': workConditionIds,
    'certificationIds': certificationIds,
    'unrestrictedFields': unrestrictedFields,
  };
}

List<String> _stringList(Object? value) => (value as List<Object?>? ?? const [])
    .whereType<String>()
    .toList(growable: false);

List<int> _intList(Object? value) => (value as List<Object?>? ?? const [])
    .whereType<num>()
    .map((item) => item.toInt())
    .toList(growable: false);
