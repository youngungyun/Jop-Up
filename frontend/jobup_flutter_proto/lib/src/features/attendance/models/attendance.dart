enum AttendanceStage {
  checkIn('출근'),
  checkOut('퇴근');

  const AttendanceStage(this.label);

  final String label;
}

/// QR 스캔 제출 결과. 실제 판정은 서버(지금은 Mock Repository)의 몫이며,
/// 화면은 이 값을 그대로 표시만 한다 — 프론트가 QR 문자열을 직접 해석하지 않는다.
enum AttendanceScanOutcome {
  success,
  expiredQr,
  wrongPosting,
  invalidFormat,
  duplicate,
}

/// 카메라 접근 권한 상태. `permission_handler`의 `PermissionStatus`를
/// 화면에서 다루기 쉬운 값으로 단순화한 것.
enum CameraPermissionStatus {
  notRequested,
  granted,
  denied,
  permanentlyDenied,
}
