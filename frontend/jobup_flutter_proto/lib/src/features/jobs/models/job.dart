enum JobFilter {
  all('전체'),
  today('오늘'),
  morning('오전'),
  available('신청 가능');

  const JobFilter(this.label);

  final String label;
}

/// 남은 자리가 정원 대비 얼마나 급한지. 색으로 알린다.
enum JobSlotUrgency {
  /// 남은 자리가 없다(대기 신청). 파란색.
  none,

  /// 정원의 20% 이하만 남았다. 빨간색으로 서두르라고 알린다.
  scarce,

  /// 아직 넉넉하다(20% 초과). 초록색.
  plenty,
}

class Job {
  const Job({
    required this.id,
    required this.type,
    required this.day,
    required this.district,
    this.sigunguCode = '',
    required this.title,
    required this.time,
    required this.pay,
    required this.recruitCount,
    required this.remainingSlots,
    required this.filters,
    required this.place,
    required this.task,
    required this.qualifications,
    this.employerDisplayName = '',
    this.employerVerified = false,
    this.employerId,
    this.workStartAt,
  });

  final String id;
  final String type;
  final String day;
  final String district;

  /// 시군구 코드 5자리. 지역 필터가 이 값으로 공고를 고른다. 없을 수 있다.
  final String sigunguCode;

  final String title;
  final String time;
  final String pay;
  final int recruitCount;
  final int remainingSlots;
  final Set<JobFilter> filters;
  final String place;
  final String task;
  final List<String> qualifications;
  final String employerDisplayName;
  final bool employerVerified;

  /// 구인자 프로필 조회에 쓰는 회원 ID. 목업 공고에는 없어서 null이 될 수 있다.
  final int? employerId;

  /// 근무 시작 일시. 근무 시간대·날짜 필터(클라이언트)가 이 값으로 공고를 고른다.
  /// 목업 등 시작 일시를 모르는 공고는 null이며, 그런 공고는 걸러내지 않는다.
  final DateTime? workStartAt;

  /// 자리가 다 차면 '0자리 남음' 대신 무엇을 할 수 있는지 알린다. 남은 수가
  /// 0이라는 사실보다 지금도 대기로 신청할 수 있다는 게 먼저 읽혀야 한다.
  String get remainingSlotsLabel =>
      isWaitlistOnly ? '대기 신청 가능' : '$remainingSlots자리 남음';

  String get recruitStatusLabel => '정원 $recruitCount명 · $remainingSlotsLabel';
  bool get isWaitlistOnly => remainingSlots <= 0;
  String get applicationButtonLabel => isWaitlistOnly ? '대기열 신청하기' : '일 신청하기';

  /// 남은 자리의 급함 정도. 0자리는 대기 신청(파랑), 정원의 20% 이하는 빨강,
  /// 그 이상은 초록.
  ///
  /// 20% 기준은 소수가 나오면 올림한다. 정원 4명이면 0.8자리를 1자리로 올려,
  /// 1자리 남았을 때부터 빨간색이 된다.
  JobSlotUrgency get slotUrgency {
    if (remainingSlots <= 0) return JobSlotUrgency.none;
    final scarceThreshold = (recruitCount * 0.2).ceil();
    return remainingSlots <= scarceThreshold
        ? JobSlotUrgency.scarce
        : JobSlotUrgency.plenty;
  }
}
