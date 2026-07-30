import '../models/schedule.dart';
import 'schedule_repository.dart';

/// 백엔드에 일정 도메인이 아직 없어 화면을 채우는 더미 값.
/// 백엔드가 준비되면 이 파일만 지우고 HttpScheduleRepository로 교체하면 된다.
///
/// 날짜를 고정값으로 박지 않고 "오늘"에서 세는 이유는, 달력이 중심인 화면이라
/// 고정 날짜를 쓰면 며칠만 지나도 확정 근무가 전부 과거 칸에 몰려 화면이
/// 빈 것처럼 보이기 때문이다.
class MockScheduleRepository implements ScheduleRepository {
  const MockScheduleRepository();

  @override
  Future<List<Schedule>> getConfirmedSchedules() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return [
      Schedule(
        id: 'schedule-today',
        jobTitle: '송정동 반찬가게 포장 보조',
        startAt: today.add(const Duration(hours: 14)),
        endAt: today.add(const Duration(hours: 17)),
        pay: 39000,
        status: ScheduleStatus.confirmed,
        travelLabel: '버스로 약 18분',
      ),
      Schedule(
        id: 'schedule-tomorrow',
        jobTitle: '수완동 마트 진열 보조',
        startAt: today.add(const Duration(days: 1, hours: 9)),
        endAt: today.add(const Duration(days: 1, hours: 13)),
        pay: 48000,
        status: ScheduleStatus.confirmed,
        travelLabel: '버스로 약 25분',
      ),
      Schedule(
        id: 'schedule-day-after',
        jobTitle: '운남동 어린이집 주방 정리',
        startAt: today.add(const Duration(days: 2, hours: 10, minutes: 30)),
        endAt: today.add(const Duration(days: 2, hours: 13, minutes: 30)),
        pay: 39000,
        status: ScheduleStatus.confirmed,
        travelLabel: '걸어서 약 12분',
      ),
    ];
  }
}
