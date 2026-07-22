import 'package:permission_handler/permission_handler.dart';

import '../models/attendance.dart';
import 'camera_permission_repository.dart';

/// `permission_handler`로 실제 카메라 권한을 다루는 구현. 위젯 테스트에서는
/// 네이티브 플랫폼 채널이 없어 그대로 쓸 수 없으므로, 테스트는 반드시
/// [MockCameraPermissionRepository]로 override해야 한다.
class PermissionHandlerCameraPermissionRepository
    implements CameraPermissionRepository {
  @override
  Future<CameraPermissionStatus> checkStatus() async =>
      _map(await Permission.camera.status);

  @override
  Future<CameraPermissionStatus> request() async =>
      _map(await Permission.camera.request());

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }

  CameraPermissionStatus _map(PermissionStatus status) => switch (status) {
    PermissionStatus.granted ||
    PermissionStatus.limited ||
    PermissionStatus.provisional => CameraPermissionStatus.granted,
    PermissionStatus.permanentlyDenied =>
      CameraPermissionStatus.permanentlyDenied,
    _ => CameraPermissionStatus.denied,
  };
}
