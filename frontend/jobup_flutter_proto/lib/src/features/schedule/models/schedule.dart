import '../../../shared/format.dart';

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

/// 근무별 출퇴근 진행 상태. 백엔드 `AttendanceStatus`와 값을 맞춘다.
/// 출근 인증 버튼의 활성/색상을 정하는 데 쓴다. 기록이 없으면 [notStarted].
enum ScheduleAttendance {
  notStarted,
  inProgress,
  completed,
  noShow;

  static ScheduleAttendance fromName(String? name) => switch (name) {
    'IN_PROGRESS' => ScheduleAttendance.inProgress,
    'COMPLETED' => ScheduleAttendance.completed,
    'NO_SHOW' => ScheduleAttendance.noShow,
    _ => ScheduleAttendance.notStarted,
  };
}

class Schedule {
  const Schedule({
    required this.id,
    required this.jobTitle,
    required this.startAt,
    required this.endAt,
    required this.pay,
    required this.status,
    this.jobPostId,
    this.travelLabel,
    this.payoutLabel,
    this.workHoursLabel,
    this.attendanceStatus = ScheduleAttendance.notStarted,
  });

  final String id;

  /// 이 일정이 어느 공고(job_post)인지. 목록·상세의 '이미 신청함' 판정에 쓴다.
  /// 정산에서 온 지난 근무 등 공고 매칭이 없는 항목은 null.
  final String? jobPostId;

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

  /// 이 근무의 출퇴근 진행 상태. 확정 카드의 출근 인증 버튼 상태를 정한다.
  final ScheduleAttendance attendanceStatus;

  /// 이미 출근 인증을 마쳤는지(진행중). 출근 버튼을 연두색·비활성으로 바꾼다.
  bool get isCheckedIn => attendanceStatus == ScheduleAttendance.inProgress;

  /// 달력 칸을 고르는 기준이 되는 날짜(시각은 버린다).
  DateTime get day => DateTime(startAt.year, startAt.month, startAt.day);

  String get payLabel => wonLabel(pay);

  /// 예: "오후 2:00~5:00 · 3시간".
  ///
  /// 시각을 모르는 항목(정산 내역에서 온 지난 근무)은 근무 시간 문구만 준다.
  String get timeRangeLabel {
    if (!endAt.isAfter(startAt)) return workHoursLabel ?? '';
    return '${clockLabel(startAt)}~${clockLabel(endAt)} · '
        '${durationLabel(startAt, endAt)}';
  }

  factory Schedule.fromJson(Map<String, Object?> json) => Schedule(
    id: '${json['id']}',
    jobPostId: json['jobPostId'] == null ? null : '${json['jobPostId']}',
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
