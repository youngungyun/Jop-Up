import '../models/waitlist_preview.dart';

abstract interface class WaitlistPreviewRepository {
  /// 대기 중인 신청 전부. 없으면 빈 목록을 반환한다.
  ///
  /// 한 사람이 여러 공고에 동시에 대기를 걸어둘 수 있어 목록으로 내려준다.
  Future<List<WaitlistPreview>> getWaitlistPreviews();

  /// 자리가 발생해 수락 가능한 대기 신청 한 건을 확정한다.
  Future<void> acceptOffer(String id);

  /// 승계 제안을 거절하고 다음 대기자에게 기회를 넘긴다.
  Future<void> rejectOffer(String id);

  /// 대기 중인 신청을 취소한다(대기열에서 스스로 빠진다).
  Future<void> cancelWaitlist(String id);
}
