/// 하루를 넷으로 나눈 근무 시간대. 공고 피드는 시간대 ID가 아니라
/// `workStartTimeFrom`/`workStartTimeTo`(하루 중 시각 범위)로 거르므로,
/// 각 시간대를 그 범위(`HH:MM:SS`)로 들고 있는다.
///
/// 피드가 시각 범위를 하나만 받으므로 시간대는 한 번에 하나만 고른다.
enum JobTimeBucket {
  morning('오전', '06:00:00', '12:00:00'),
  afternoon('오후', '12:00:00', '18:00:00'),
  evening('저녁', '18:00:00', '23:59:59'),
  dawn('심야', '00:00:00', '06:00:00');

  const JobTimeBucket(this.label, this.from, this.to);

  /// 화면에 보여줄 이름(예: `오전`).
  final String label;

  /// 시간대 시작 시각. `HH:MM:SS`.
  final String from;

  /// 시간대 끝 시각. `HH:MM:SS`.
  final String to;

  /// 공고 시작 시각이 이 시간대에 드는지. 근무 시간대 필터(클라이언트)가 쓴다.
  bool matchesStart(DateTime dateTime) {
    final hour = dateTime.hour;
    return switch (this) {
      JobTimeBucket.morning => hour >= 6 && hour < 12,
      JobTimeBucket.afternoon => hour >= 12 && hour < 18,
      JobTimeBucket.evening => hour >= 18,
      JobTimeBucket.dawn => hour < 6,
    };
  }
}
