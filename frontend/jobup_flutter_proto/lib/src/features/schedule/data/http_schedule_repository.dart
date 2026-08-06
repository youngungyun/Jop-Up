import '../../../core/network/api_client.dart';
import '../models/schedule.dart';
import 'schedule_repository.dart';

/// 실제 백엔드(Spring) 확정 일정 API.
///
/// `GET /api/applications/schedules?memberId=` — 확정 근무만, 끝난 근무는 정산 도메인 몫.
class HttpScheduleRepository implements ScheduleRepository {
  const HttpScheduleRepository({
    required this.apiClient,
    required this.memberId,
  });

  final ApiClient apiClient;

  /// 인증(JWT) 연동 전 임시.
  final int memberId;

  @override
  Future<List<Schedule>> getConfirmedSchedules() async {
    final response = await apiClient.get(
      '/api/applications/schedules',
      query: {'memberId': memberId},
    );
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(
          (json) => Schedule(
            id: '${json['applicationId']}',
            jobPostId: json['jobPostId'] == null
                ? null
                : '${json['jobPostId']}',
            jobTitle: json['jobTitle'] as String? ?? '',
            startAt: DateTime.parse(json['startAt'] as String),
            endAt: DateTime.parse(json['endAt'] as String),
            pay: (json['pay'] as num?)?.toInt() ?? 0,
            status: ScheduleStatus.confirmed,
            attendanceStatus: ScheduleAttendance.fromName(
              json['attendanceStatus'] as String?,
            ),
          ),
        )
        .toList(growable: false);
  }
}
