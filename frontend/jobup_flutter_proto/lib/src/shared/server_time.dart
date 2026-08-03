/// 백엔드의 offset 없는 `LocalDateTime`을 한국 시간(UTC+9)으로 해석한다.
///
/// 서버가 `Z` 또는 offset을 포함해 보내기 시작하면 [DateTime.parse]의 결과를
/// 그대로 사용한다.
DateTime? parseKoreaLocalDateTime(Object? value) {
  final parsed = DateTime.tryParse(value is String ? value : '');
  if (parsed == null) return null;
  if (parsed.isUtc ||
      (value as String).contains(RegExp(r'(Z|[+-]\d\d:\d\d)$'))) {
    return parsed.toLocal();
  }

  final instant = DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  ).subtract(const Duration(hours: 9));
  return instant.toLocal();
}
