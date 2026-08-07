enum AttendanceStage {
  checkIn('출근', 'CHECK_IN'),
  checkOut('퇴근', 'CHECK_OUT');

  const AttendanceStage(this.label, this.codeType);

  final String label;

  /// 백엔드 `CodeType` enum 값. QR 코드 발급(`?type=`)과 출/퇴근 처리 응답의
  /// `type` 필드가 이 문자열을 사용한다.
  final String codeType;
}

/// QR 스캔 제출 결과. 실제 판정은 서버(Mock 또는 실제 백엔드)의 몫이며,
/// 화면은 이 값을 그대로 표시만 한다 — 프론트가 QR 문자열을 직접 해석하지 않는다.
enum AttendanceScanOutcome {
  success,
  expiredQr,
  wrongPosting,
  invalidFormat,
  duplicate,

  /// 서버에 연결하지 못했거나 예상 못 한 오류가 났을 때. QR 자체 문제가
  /// 아니므로 "다시 시도" 흐름으로 안내한다.
  serverError,
}

/// 카메라 접근 권한 상태. `permission_handler`의 `PermissionStatus`를
/// 화면에서 다루기 쉬운 값으로 단순화한 것.
enum CameraPermissionStatus {
  notRequested,
  granted,
  denied,
  permanentlyDenied,
}
