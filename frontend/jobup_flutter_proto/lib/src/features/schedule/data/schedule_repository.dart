import '../models/schedule.dart';

/// 확정된 근무 일정을 가져온다.
///
/// 끝낸 일은 여기서 내려주지 않는다. 정산 도메인이 이미 같은 근무를 들고
/// 있어서, 두 곳이 각자 목록을 만들면 화면마다 숫자가 어긋난다.
/// 달력은 이 목록과 정산 내역을 합쳐서 그린다([scheduleCalendarProvider] 참고).
abstract interface class ScheduleRepository {
  Future<List<Schedule>> getConfirmedSchedules();
}
