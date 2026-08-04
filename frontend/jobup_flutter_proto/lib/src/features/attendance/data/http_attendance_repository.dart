import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../models/attendance.dart';
import 'attendance_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 출퇴근 Repository.
///
/// - QR 코드 발급: `GET /api/job-posts/{jobPostId}/code?type={CHECK_IN|CHECK_OUT}`
///   → `{ "code": "..." }`. 고용주 화면이 이 문자열을 그대로 QR 이미지로 만든다.
/// - 출/퇴근 처리: `POST /api/attendance` 본문 `{ "code": "..." }`.
///   서버가 코드만으로 출근/퇴근 종류와 유효성을 판정하므로, 화면이 넘겨준
///   scheduleId·stage는 요청에 싣지 않는다(계약 유지를 위해 받기만 한다).
class HttpAttendanceRepository implements AttendanceRepository {
  const HttpAttendanceRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<String> issueQrToken({
    required String scheduleId,
    required AttendanceStage stage,
  }) async {
    // 고용주 화면에서 넘어온 scheduleId는 실제로는 공고 ID(jobPostId)다.
    final response = await apiClient.get(
      '/api/job-posts/$scheduleId/code',
      query: {'type': stage.codeType},
    );
    final data = response.data;
    if (data is! Map<String, Object?> || data['code'] is! String) {
      throw const ApiException(message: 'QR 코드를 발급받지 못했어요.');
    }
    return data['code'] as String;
  }

  @override
  Future<AttendanceScanOutcome> submitScan({
    required String scheduleId,
    required AttendanceStage stage,
    required String scannedValue,
  }) async {
    try {
      await apiClient.post('/api/attendance', body: {'code': scannedValue});
      // 200이면 출/퇴근이 정상 기록됐다. 응답의 type·status·processedAt은
      // 현재 결과 화면에서 쓰지 않으므로 성공 여부만 전달한다.
      return AttendanceScanOutcome.success;
    } on ApiException catch (error) {
      debugPrint('[Attendance] 스캔 실패(${error.statusCode}): ${error.message}');
      return switch (error.statusCode) {
        // 400: 코드가 유효하지 않음(손상·형식 오류·만료 등 서버가 거부).
        400 => AttendanceScanOutcome.invalidFormat,
        // 404: 현재 근무에 기록이 없음 → 오늘 근무와 다른 공고의 QR로 안내.
        404 => AttendanceScanOutcome.wrongPosting,
        // 409: 순서 위반(출근 없이 퇴근 등)·이미 처리됨·노쇼 상태 → 중복 안내.
        409 => AttendanceScanOutcome.duplicate,
        // 그 외(네트워크 오류·타임아웃·5xx)는 QR 문제가 아니므로 재시도 안내.
        _ => AttendanceScanOutcome.serverError,
      };
    }
  }
}
