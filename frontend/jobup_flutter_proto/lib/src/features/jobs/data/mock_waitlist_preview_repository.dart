import '../models/waitlist_preview.dart';
import 'waitlist_preview_repository.dart';

/// 대기열 조회 API 연동 전까지 사용하는 메모리 Mock 구현체.
/// 3명 뽑는 공고에 7번째로 지원한 상태에서 시작해, 새로고침 버튼 동작을
/// 눈에 보이게 시연하기 위해 조회할 때마다 순번을 1명씩 앞당긴다(대기
/// 상태를 유지하도록 recruitCount + 1에서 멈춘다).
class MockWaitlistPreviewRepository implements WaitlistPreviewRepository {
  static const _recruitCount = 3;
  int _position = 7;

  @override
  Future<WaitlistPreview?> getWaitlistPreview() async {
    if (_position > _recruitCount + 1) _position -= 1;
    return WaitlistPreview(
      jobTitle: '수완동 마트 진열 보조',
      position: _position,
      recruitCount: _recruitCount,
    );
  }
}
