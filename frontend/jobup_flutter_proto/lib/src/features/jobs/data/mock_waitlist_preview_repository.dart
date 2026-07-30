import '../models/waitlist_preview.dart';
import 'waitlist_preview_repository.dart';

/// 대기열 조회 API 연동 전까지 사용하는 메모리 Mock 구현체.
/// 3명 뽑는 공고에 7번째로 지원한 상태에서 시작해, 새로고침 버튼 동작을
/// 눈에 보이게 시연하기 위해 조회할 때마다 순번을 1명씩 앞당긴다. 내 앞의
/// 대기자가 0명이 된 다음 조회에서는 자리가 발생해 수락 가능한 상태가 된다.
class MockWaitlistPreviewRepository implements WaitlistPreviewRepository {
  static const _recruitCount = 3;
  int _position = 7;
  bool _offerAvailable = false;
  bool _hasWaitlist = true;

  @override
  Future<WaitlistPreview?> getWaitlistPreview() async {
    if (!_hasWaitlist) return null;

    if (_position > _recruitCount + 1) {
      _position -= 1;
    } else {
      _offerAvailable = true;
    }

    // 근무일은 오늘에서 세어 둔다. 고정 날짜를 박으면 며칠만 지나도 "지난
    // 날짜의 자리를 수락하라"는 화면이 된다.
    final now = DateTime.now();
    final workDay = DateTime(now.year, now.month, now.day + 4);

    return WaitlistPreview(
      jobTitle: '수완동 마트 진열 보조',
      position: _position,
      recruitCount: _recruitCount,
      startAt: workDay.add(const Duration(hours: 9)),
      endAt: workDay.add(const Duration(hours: 13)),
      pay: 48000,
      status: _offerAvailable
          ? WaitlistPreviewStatus.offerAvailable
          : WaitlistPreviewStatus.waiting,
    );
  }

  @override
  Future<void> acceptOffer() async {
    if (!_offerAvailable) {
      throw StateError('아직 수락할 수 있는 자리가 없습니다.');
    }
    _hasWaitlist = false;
  }
}
