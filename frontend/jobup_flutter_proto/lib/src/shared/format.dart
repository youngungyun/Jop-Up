const _weekdayNames = ['월', '화', '수', '목', '금', '토', '일'];

/// 원 단위 금액에 천 단위 쉼표를 넣는다. 예: 39000 → "39,000원".
String wonLabel(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}원';

/// 예: "오후 2:00".
///
/// 24시간제 대신 오전·오후로 읽어 준다. 중장년 사용자에게 "14시"보다
/// "오후 2시"가 익숙해서다.
String clockLabel(DateTime time) {
  final hour12 = switch (time.hour % 12) {
    0 => 12,
    final hour => hour,
  };
  final minute = time.minute.toString().padLeft(2, '0');
  return '${time.hour < 12 ? '오전' : '오후'} $hour12:$minute';
}

/// 예: "8월 3일 월요일".
String dateLabel(DateTime date) =>
    '${date.month}월 ${date.day}일 ${_weekdayNames[date.weekday - 1]}요일';

/// 예: "4시간". 30분 단위까지는 소수로 보여 준다.
String durationLabel(DateTime start, DateTime end) {
  final hours = end.difference(start).inMinutes / 60;
  return hours == hours.roundToDouble()
      ? '${hours.round()}시간'
      : '${hours.toStringAsFixed(1)}시간';
}
