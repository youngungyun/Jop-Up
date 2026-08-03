import '../../../shared/format.dart';

enum WaitlistPreviewStatus { waiting, offerAvailable }

class WaitlistPreview {
  const WaitlistPreview({
    required this.id,
    required this.jobTitle,
    required this.position,
    required this.recruitCount,
    this.jobPostId,
    this.startAt,
    this.endAt,
    this.pay,
    this.status = WaitlistPreviewStatus.waiting,
    this.offerExpiresAt,
  });

  /// 대기 신청 식별자. 여러 건을 동시에 걸어둘 수 있어, 수락·취소가 어느
  /// 신청을 가리키는지 이 값으로 정한다.
  final String id;

  final String? jobPostId;

  final String jobTitle;

  /// 대기 중인 근무의 시작·종료 시각과 급여.
  ///
  /// 자리가 났을 때 "언제 일하는 자리인지" 모르면 수락 여부를 판단할 수 없어
  /// 화면에 반드시 보여 준다. 서버가 아직 안 내려주는 경우를 대비해 nullable로
  /// 두고, 없으면 해당 줄을 그리지 않는다.
  final DateTime? startAt;
  final DateTime? endAt;

  /// 원 단위 금액.
  final int? pay;

  /// 전체 지원자 중 내 순번(예: 3명 뽑는 공고에 4번째로 지원하면 4).
  final int position;

  /// 이 공고가 뽑는 인원 수.
  final int recruitCount;

  /// 서버가 알려준 현재 대기 상태.
  final WaitlistPreviewStatus status;

  final DateTime? offerExpiresAt;

  /// 확정 인원을 제외한 대기열에서의 내 번호.
  int get waitlistNumber {
    final number = position - recruitCount;
    return number > 0 ? number : 1;
  }

  /// 대기열에서 내 앞에 남아 있는 사람 수.
  int get aheadCount {
    final count = waitlistNumber - 1;
    return count > 0 ? count : 0;
  }

  bool get isOfferExpired =>
      status == WaitlistPreviewStatus.offerAvailable &&
      offerExpiresAt != null &&
      !offerExpiresAt!.isAfter(DateTime.now());

  bool get canAccept =>
      status == WaitlistPreviewStatus.offerAvailable && !isOfferExpired;

  /// 예: "8월 3일 월요일". 근무일을 모르면 null.
  String? get workDateLabel => startAt == null ? null : dateLabel(startAt!);

  /// 예: "오전 9:00~오후 1:00". 시각을 모르면 null.
  ///
  /// 근무 길이("4시간")는 [workDurationLabel]로 따로 뺐다. 한 줄에 붙이면
  /// 글자를 키운 화면에서 시각 범위 한가운데가 잘려 두 줄로 접힌다.
  String? get workTimeLabel {
    final start = startAt;
    final end = endAt;
    if (start == null || end == null) return null;
    return '${clockLabel(start)}~${clockLabel(end)}';
  }

  /// 예: "4시간". 시각을 모르면 null.
  String? get workDurationLabel {
    final start = startAt;
    final end = endAt;
    if (start == null || end == null) return null;
    return durationLabel(start, end);
  }

  /// 예: "48,000원". 급여를 모르면 null.
  ///
  /// 근무 길이를 여기에 붙이지 않는다. "48,000원 · 4시간"은 시급인지 총액인지
  /// 헷갈린다. 돈은 돈 줄에만 둔다.
  String? get payLabel => pay == null ? null : wonLabel(pay!);
}
