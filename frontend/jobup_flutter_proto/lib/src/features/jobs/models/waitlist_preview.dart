class WaitlistPreview {
  const WaitlistPreview({
    required this.jobTitle,
    required this.position,
    required this.recruitCount,
  });

  final String jobTitle;

  /// 전체 지원자 중 내 순번(예: 3명 뽑는 공고에 4번째로 지원하면 4).
  final int position;

  /// 이 공고가 뽑는 인원 수.
  final int recruitCount;

  /// 내 앞의 몇 명이 취소해야 자리가 나는지. 대기 상태라면 position이
  /// recruitCount보다 항상 크므로(그렇지 않으면 이미 확정) 0 미만이 되지
  /// 않는다.
  int get remaining => position - recruitCount;
}
