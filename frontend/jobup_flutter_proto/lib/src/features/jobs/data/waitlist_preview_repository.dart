import '../models/waitlist_preview.dart';

abstract interface class WaitlistPreviewRepository {
  /// 현재 대기 중인 신청이 없으면 null을 반환한다.
  Future<WaitlistPreview?> getWaitlistPreview();

  /// 자리가 발생해 수락 가능한 대기 신청을 확정한다.
  Future<void> acceptOffer();
}
