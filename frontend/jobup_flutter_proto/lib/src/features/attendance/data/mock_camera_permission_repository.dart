import '../models/attendance.dart';
import 'camera_permission_repository.dart';

/// 테스트와 위젯 데모용 구현. 실제 OS 권한 다이얼로그 없이 상태만 흉내 낸다.
class MockCameraPermissionRepository implements CameraPermissionRepository {
  MockCameraPermissionRepository({
    CameraPermissionStatus initialStatus = CameraPermissionStatus.notRequested,
  }) : _status = initialStatus;

  CameraPermissionStatus _status;

  /// [request]가 반환할 값을 미리 지정해 허용/거부 분기를 테스트에서 재현한다.
  CameraPermissionStatus nextRequestResult = CameraPermissionStatus.granted;

  @override
  Future<CameraPermissionStatus> checkStatus() async => _status;

  @override
  Future<CameraPermissionStatus> request() async {
    _status = nextRequestResult;
    return _status;
  }

  @override
  Future<void> openSettings() async {
    // 설정 화면에서 사용자가 허용하고 돌아온 상황을 흉내 낸다.
    _status = CameraPermissionStatus.granted;
  }
}
