import 'package:flutter/foundation.dart';

import '../models/attendance.dart';
import 'attendance_repository.dart';

class MockAttendanceRepository implements AttendanceRepository {
  final Set<String> _completedKeys = {};

  @override
  Future<String> issueQrToken({
    required String scheduleId,
    required AttendanceStage stage,
  }) async {
    debugPrint('[Attendance] QR 발급 요청: $scheduleId / ${stage.label}');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final token =
        'QR-$scheduleId-${stage.name}-${DateTime.now().millisecondsSinceEpoch}';
    debugPrint('[Attendance] QR 발급 완료: $token');
    return token;
  }

  @override
  Future<AttendanceScanOutcome> submitScan({
    required String scheduleId,
    required AttendanceStage stage,
    required String scannedValue,
  }) async {
    debugPrint(
      '[Attendance] 스캔 제출: $scheduleId / ${stage.label} / $scannedValue',
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final outcome = switch (scannedValue) {
      mockScanExpiredValue => AttendanceScanOutcome.expiredQr,
      mockScanWrongPostingValue => AttendanceScanOutcome.wrongPosting,
      mockScanInvalidFormatValue => AttendanceScanOutcome.invalidFormat,
      mockScanValidValue => _resolveValidScan(scheduleId, stage),
      _ => AttendanceScanOutcome.invalidFormat,
    };

    debugPrint('[Attendance] 스캔 결과: $outcome');
    return outcome;
  }

  AttendanceScanOutcome _resolveValidScan(
    String scheduleId,
    AttendanceStage stage,
  ) {
    final key = '$scheduleId:${stage.name}';
    if (_completedKeys.contains(key)) {
      return AttendanceScanOutcome.duplicate;
    }
    _completedKeys.add(key);
    return AttendanceScanOutcome.success;
  }
}
