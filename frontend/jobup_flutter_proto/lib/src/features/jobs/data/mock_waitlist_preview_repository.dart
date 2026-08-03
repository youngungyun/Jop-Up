import '../models/waitlist_preview.dart';
import 'waitlist_preview_repository.dart';

/// 대기열 조회 API 연동 전까지 사용하는 메모리 Mock 구현체.
///
/// 새로고침 버튼이 동작하는 걸 눈에 보이게 시연하려고, 조회할 때마다 각
/// 신청의 순번을 1명씩 앞당긴다. 내 앞의 대기자가 0명이 된 다음 조회에서는
/// 자리가 발생해 수락 가능한 상태가 된다.
///
/// 시작 순번을 서로 다르게 둔 이유는, 자리가 난 신청과 아직 한참 기다려야
/// 하는 신청이 섞였을 때 화면이 어떻게 보이는지 확인하기 위해서다.
class MockWaitlistPreviewRepository implements WaitlistPreviewRepository {
  static const _recruitCount = 3;

  final _entries = [
    _MockEntry(
      id: 'waitlist-1',
      jobTitle: '수완동 마트 진열 보조',
      daysFromToday: 4,
      startHour: 9,
      endHour: 13,
      pay: 48000,
      position: 7,
    ),
    _MockEntry(
      id: 'waitlist-2',
      jobTitle: '하남동 물류센터 소포 분류',
      daysFromToday: 6,
      startHour: 18,
      endHour: 22,
      pay: 54000,
      position: 12,
    ),
    _MockEntry(
      id: 'waitlist-3',
      jobTitle: '운남동 어린이집 주방 정리',
      daysFromToday: 9,
      startHour: 10,
      endHour: 13,
      pay: 39000,
      position: 15,
    ),
  ];

  @override
  Future<List<WaitlistPreview>> getWaitlistPreviews() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      for (final entry in _entries)
        if (!entry.accepted) entry.advance().toPreview(today, _recruitCount),
    ];
  }

  @override
  Future<void> acceptOffer(String id) async {
    final entry = _entries.where((candidate) => candidate.id == id).firstOrNull;
    if (entry == null || !entry.offered) {
      throw StateError('아직 수락할 수 있는 자리가 없습니다.');
    }
    entry.accepted = true;
  }

  @override
  Future<void> rejectOffer(String id) async {
    final entry = _entries.where((candidate) => candidate.id == id).firstOrNull;
    if (entry == null || !entry.offered) {
      throw StateError('아직 거절할 수 있는 제안이 없습니다.');
    }
    entry.accepted = true;
  }

  @override
  Future<void> cancelWaitlist(String id) async {
    // 대기중이든 수락 가능이든 스스로 대기열에서 빠진다. 목록에서 사라지도록
    // 처리(수락 완료와 같은 방식으로 목록에서 제외한다).
    final entry = _entries.where((candidate) => candidate.id == id).firstOrNull;
    if (entry == null) {
      throw StateError('취소할 대기 신청을 찾지 못했습니다.');
    }
    entry.accepted = true;
  }
}

class _MockEntry {
  _MockEntry({
    required this.id,
    required this.jobTitle,
    required this.daysFromToday,
    required this.startHour,
    required this.endHour,
    required this.pay,
    required this.position,
  });

  final String id;
  final String jobTitle;
  final int daysFromToday;
  final int startHour;
  final int endHour;
  final int pay;

  int position;
  bool offered = false;
  bool accepted = false;

  _MockEntry advance() {
    if (position > MockWaitlistPreviewRepository._recruitCount + 1) {
      position -= 1;
    } else {
      offered = true;
    }
    return this;
  }

  WaitlistPreview toPreview(DateTime today, int recruitCount) {
    // 근무일은 오늘에서 센다. 고정 날짜를 박으면 며칠만 지나도 "지난 날짜의
    // 자리를 수락하라"는 화면이 된다.
    final day = today.add(Duration(days: daysFromToday));
    return WaitlistPreview(
      id: id,
      jobTitle: jobTitle,
      position: position,
      recruitCount: recruitCount,
      startAt: day.add(Duration(hours: startHour)),
      endAt: day.add(Duration(hours: endHour)),
      pay: pay,
      status: offered
          ? WaitlistPreviewStatus.offerAvailable
          : WaitlistPreviewStatus.waiting,
    );
  }
}
