/// 달력에 찍히는 근무 1건.
///
/// "대기중인 신청"은 여기에 담지 않는다. 아직 날짜가 확정되지 않아 달력의
/// 어느 칸에도 놓을 수 없기 때문이다. 그쪽은 [WaitlistPreview]가 따로 맡는다.
enum ScheduleStatus {
  /// 근무가 확정됐고 아직 하지 않은 일.
  confirmed('확정'),

  /// 이미 끝낸 일.
  done('근무 완료');

  const ScheduleStatus(this.label);

  final String label;
}

class Schedule {
  const Schedule({
    required this.id,
    required this.jobTitle,
    required this.startAt,
    required this.endAt,
    required this.pay,
    required this.status,
    this.travelLabel,
    this.payoutLabel,
    this.workHoursLabel,
  });

  final String id;
  final String jobTitle;
  final DateTime startAt;
  final DateTime endAt;

  /// 원 단위 금액.
  final int pay;

  final ScheduleStatus status;

  /// 가는 길 안내. 예: "버스로 약 18분". 없을 수 있다.
  final String? travelLabel;

  /// 끝낸 일의 정산 상태 문구. 예: "지급 완료". [ScheduleStatus.done]에만 있다.
  final String? payoutLabel;

  /// 서버가 문구로 내려주는 근무 시간. 예: "3시간".
  ///
  /// 끝낸 일은 정산 내역에서 가져오는데 거기에는 시각이 없다. 그런 항목은
  /// [startAt]과 [endAt]이 같고, 대신 이 문구로 근무 시간을 보여준다.
  final String? workHoursLabel;

  /// 달력 칸을 고르는 기준이 되는 날짜(시각은 버린다).
  DateTime get day => DateTime(startAt.year, startAt.month, startAt.day);

  String get payLabel => wonLabel(pay);

  /// 예: "오후 2:00~5:00 · 3시간".
  ///
  /// 시각을 모르는 항목(정산 내역에서 온 지난 근무)은 근무 시간 문구만 준다.
  String get timeRangeLabel {
    final minutes = endAt.difference(startAt).inMinutes;
    if (minutes <= 0) return workHoursLabel ?? '';
    final hours = minutes / 60;
    final durationLabel = hours == hours.roundToDouble()
        ? '${hours.round()}시간'
        : '${hours.toStringAsFixed(1)}시간';
    return '${_clockLabel(startAt)}~${_clockLabel(endAt)} · $durationLabel';
  }

  factory Schedule.fromJson(Map<String, Object?> json) => Schedule(
    id: '${json['id']}',
    jobTitle: json['jobTitle'] as String? ?? '',
    startAt: DateTime.parse(json['startAt'] as String),
    endAt: DateTime.parse(json['endAt'] as String),
    pay: (json['pay'] as num?)?.toInt() ?? 0,
    status: json['status'] == 'DONE'
        ? ScheduleStatus.done
        : ScheduleStatus.confirmed,
    travelLabel: json['travelLabel'] as String?,
    payoutLabel: json['payoutLabel'] as String?,
    workHoursLabel: json['workHoursLabel'] as String?,
  );
}

/// 예: "오후 2:00". 12시간제로 읽어 주는 편이 중장년 사용자에게 익숙하다.
String _clockLabel(DateTime time) {
  final isMorning = time.hour < 12;
  final hour12 = switch (time.hour % 12) {
    0 => 12,
    final hour => hour,
  };
  final minute = time.minute.toString().padLeft(2, '0');
  return '${isMorning ? '오전' : '오후'} $hour12:$minute';
}

/// 원 단위 금액에 천 단위 쉼표를 넣는다. 예: 39000 → "39,000원".
String wonLabel(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}원';
