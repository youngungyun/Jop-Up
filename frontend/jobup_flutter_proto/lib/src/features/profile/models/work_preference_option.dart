/// 근무 시간대·근무 조건 선택지 하나를 나타낸다.
///
/// 두 카탈로그는 서버 응답이 ID 키 이름(`workTimeId` / `workConditionId`)만
/// 다르고 나머지 구조가 같아서 한 모델로 표현한다. 대신 Repository 메서드를
/// 시간용과 조건용으로 나눠 두어 서로 다른 ID가 섞여 전달되지 않게 한다.
class WorkPreferenceOption {
  const WorkPreferenceOption({
    required this.id,
    required this.code,
    required this.details,
  });

  /// 서버가 부여한 카탈로그 ID. 선호 항목 저장에 이 값을 그대로 보낸다.
  final int id;

  /// 비즈니스 키(예: `WEEKDAY_MORNING`). 표시에는 사용하지 않는다.
  final String code;

  /// 화면에 표시할 문구(예: `평일 오전 (06시~12시)`).
  final String details;

  factory WorkPreferenceOption.fromJson(
    Map<String, Object?> json, {
    required String idKey,
  }) => WorkPreferenceOption(
    id: (json[idKey] as num?)?.toInt() ?? 0,
    code: json['code'] as String? ?? '',
    details: json['details'] as String? ?? '',
  );

  @override
  bool operator ==(Object other) =>
      other is WorkPreferenceOption &&
      other.id == id &&
      other.code == code &&
      other.details == details;

  @override
  int get hashCode => Object.hash(id, code, details);
}
