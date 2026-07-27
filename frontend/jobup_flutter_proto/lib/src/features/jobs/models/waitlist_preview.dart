enum WaitlistPreviewStatus { waiting, offerAvailable }

class WaitlistPreview {
  const WaitlistPreview({
    required this.jobTitle,
    required this.position,
    required this.recruitCount,
    this.status = WaitlistPreviewStatus.waiting,
  });

  final String jobTitle;

  /// 전체 지원자 중 내 순번(예: 3명 뽑는 공고에 4번째로 지원하면 4).
  final int position;

  /// 이 공고가 뽑는 인원 수.
  final int recruitCount;

  /// 서버가 알려준 현재 대기 상태.
  final WaitlistPreviewStatus status;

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

  bool get canAccept => status == WaitlistPreviewStatus.offerAvailable;
}
