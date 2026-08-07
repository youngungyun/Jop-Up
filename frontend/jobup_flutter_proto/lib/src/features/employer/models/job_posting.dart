enum JobPostingStatus {
  recruiting('모집중'),
  closed('마감'),
  canceled('취소');

  const JobPostingStatus(this.label);

  final String label;

  /// 아직 지원을 받는 중인지. 배지 강조 등 표시용.
  bool get isRecruiting => this == JobPostingStatus.recruiting;

  /// 구인자가 아직 취소할 수 있는 상태인지.
  /// 마감된 공고도 근무 시작 전까지는 취소할 수 있다(26.07.23 확정).
  /// 실제 가능 여부는 서버가 근무 시작 시각까지 보고 최종 판정한다.
  bool get isCancelable => this != JobPostingStatus.canceled;
}

class ConfirmedApplicant {
  const ConfirmedApplicant({
    required this.id,
    required this.name,
    required this.confirmedAt,
  });

  final String id;
  final String name;
  final DateTime confirmedAt;
}

/// 공고 작성 폼에서 입력받는 값. 서버가 없는 동안은 이 값을 그대로
/// [JobPostingRepository.createJobPosting]에 전달해 Mock에서 [JobPosting]을 만든다.
///
/// 의도적으로 성별·연령 조건 필드를 두지 않는다 (원근 작업 우선순위 문서 요구사항).
class JobPostingDraft {
  const JobPostingDraft({
    required this.title,
    required this.description,
    required this.workStartAt,
    required this.workEndAt,
    required this.applicationDeadline,
    required this.location,
    required this.payAmount,
    required this.capacity,
    this.requiredQualification,
    this.requiredCertificationIds = const [],
    this.minTrustScore,
    this.zipCode,
    this.bcode,
    this.sigunguCode,
    this.sido,
    this.sigungu,
  });

  final String title;
  final String description;
  final DateTime workStartAt;
  final DateTime workEndAt;

  /// 모집 마감 일시. 이 시각이 지나면 서버가 공고를 자동으로 마감한다(26.07.23 확정).
  /// 구인자가 직접 마감하는 기능은 없으므로, 이 값이 모집 종료의 유일한 기준이다.
  final DateTime applicationDeadline;

  final String location;

  /// 1명이 근무를 모두 마쳤을 때 받는 총 지급액(원). 서버 `pay`와 같은 의미이고
  /// 퇴근 정산이 이 값을 그대로 지급하므로, 시급 같은 다른 단위가 들어오면 안 된다.
  final int payAmount;

  final int capacity;
  final String? requiredQualification;

  /// 공고가 요구하는 자격증 ID들. 등록/수정 시 서버로 보낸다(빈 목록이면 제한 없음).
  final List<int> requiredCertificationIds;

  final int? minTrustScore;

  /// 주소 검색 결과에서 선택한 행정구역 정보. 공고 등록 API는 지역 기반
  /// 탐색에 이 코드들이 필요하므로 HTTP Repository에서 누락 여부를 다시
  /// 검증한다.
  final String? zipCode;
  final String? bcode;
  final String? sigunguCode;
  final String? sido;
  final String? sigungu;
}

class JobPosting {
  const JobPosting({
    required this.id,
    required this.title,
    required this.description,
    required this.workStartAt,
    required this.workEndAt,
    required this.location,
    required this.payAmount,
    required this.capacity,
    required this.status,
    this.applicationDeadline,
    this.addressBase,
    this.addressDetail,
    this.bcode,
    this.sigunguCode,
    this.sido,
    this.sigungu,
    this.requiredQualification,
    this.requiredCertifications = const [],
    this.minTrustScore,
    this.confirmedApplicants = const [],
    this._confirmedCount,
  });

  final String id;
  final String title;
  final String description;
  final DateTime workStartAt;
  final DateTime workEndAt;
  final String location;

  /// 1명이 근무를 모두 마쳤을 때 받는 총 지급액(원). 서버 `pay`와 같은 의미다.
  final int payAmount;

  final int capacity;
  final JobPostingStatus status;
  final DateTime? applicationDeadline;
  final String? addressBase;
  final String? addressDetail;
  final String? bcode;
  final String? sigunguCode;
  final String? sido;
  final String? sigungu;
  final String? requiredQualification;

  /// 공고가 요구하는 필수 자격증(이름 표시·수정 화면 선택 복원용). 서버 응답의
  /// requiredCertifications(id·name)에서 채운다.
  final List<RequiredCertification> requiredCertifications;

  final int? minTrustScore;
  final List<ConfirmedApplicant> confirmedApplicants;

  /// 서버가 준 확정 인원 수. 명단 API가 없어 목록은 비어도 수는 정확해야 한다.
  final int? _confirmedCount;

  int get confirmedCount => _confirmedCount ?? confirmedApplicants.length;

  String get payLabel => '총 지급액 ${_withComma(payAmount)}원';

  String get capacityLabel => '$confirmedCount / $capacity명 확정';

  String get workTimeRangeLabel => _formatWorkRange(workStartAt, workEndAt);

  bool get canEdit =>
      status.isRecruiting &&
      applicationDeadline != null &&
      addressBase?.isNotEmpty == true &&
      sigunguCode?.isNotEmpty == true &&
      sido?.isNotEmpty == true &&
      sigungu?.isNotEmpty == true;

  JobPosting copyWith({
    JobPostingStatus? status,
    List<ConfirmedApplicant>? confirmedApplicants,
  }) => JobPosting(
    id: id,
    title: title,
    description: description,
    workStartAt: workStartAt,
    workEndAt: workEndAt,
    location: location,
    payAmount: payAmount,
    capacity: capacity,
    status: status ?? this.status,
    applicationDeadline: applicationDeadline,
    addressBase: addressBase,
    addressDetail: addressDetail,
    bcode: bcode,
    sigunguCode: sigunguCode,
    sido: sido,
    sigungu: sigungu,
    requiredQualification: requiredQualification,
    requiredCertifications: requiredCertifications,
    minTrustScore: minTrustScore,
    confirmedApplicants: confirmedApplicants ?? this.confirmedApplicants,
    confirmedCount: _confirmedCount,
  );
}

/// 공고가 요구하는 자격증 한 건(id·이름). 서버 requiredCertifications와 맞춘다.
class RequiredCertification {
  const RequiredCertification({required this.id, required this.name});

  final int id;
  final String name;
}

String _withComma(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (match) => ',',
);

const _weekdayLabels = ['월', '화', '수', '목', '금', '토', '일'];

String _formatWorkAt(DateTime dateTime) {
  final weekday = _weekdayLabels[dateTime.weekday - 1];
  return '${dateTime.month}월 ${dateTime.day}일($weekday) ${_formatTimeOnly(dateTime)}';
}

String _formatTimeOnly(DateTime dateTime) {
  final period = dateTime.hour < 12 ? '오전' : '오후';
  final hour12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '$period $hour12:$minute';
}

bool _isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _formatWorkRange(DateTime start, DateTime end) {
  final startLabel = _formatWorkAt(start);
  final endLabel = _isSameDate(start, end)
      ? _formatTimeOnly(end)
      : _formatWorkAt(end);
  return '$startLabel ~ $endLabel';
}
