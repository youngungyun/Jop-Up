import '../models/attendance.dart';

/// 카메라로 실제 QR을 스캔하는 기능은 아직 붙이지 않았다(문서 안내에 따라
/// 백엔드 확정 전까지 보류). 대신 [QrScanPage]의 시뮬레이션 버튼이 아래
/// 값 중 하나를 "스캔된 값"으로 전달하고, 이 값을 어떤 결과로 볼지는
/// 전적으로 Repository(= 서버 역할)가 판정한다. 화면은 QR 문자열 자체를
/// 해석하지 않는다.
const mockScanValidValue = 'MOCK_VALID';
const mockScanExpiredValue = 'MOCK_EXPIRED';
const mockScanWrongPostingValue = 'MOCK_WRONG_POSTING';
const mockScanInvalidFormatValue = 'MOCK_INVALID_FORMAT';

abstract interface class AttendanceRepository {
  /// 고용주 화면에 표시할 QR에 담을 토큰을 발급받는다.
  Future<String> issueQrToken({
    required String scheduleId,
    required AttendanceStage stage,
  });

  /// 근로자가 스캔한 값을 제출하고 서버(Mock)가 판정한 결과를 받는다.
  Future<AttendanceScanOutcome> submitScan({
    required String scheduleId,
    required AttendanceStage stage,
    required String scannedValue,
  });
}
