import '../models/attendance.dart';

abstract interface class CameraPermissionRepository {
  Future<CameraPermissionStatus> checkStatus();

  Future<CameraPermissionStatus> request();

  /// 영구 거부 상태에서 OS 설정 화면으로 이동한다.
  Future<void> openSettings();
}
