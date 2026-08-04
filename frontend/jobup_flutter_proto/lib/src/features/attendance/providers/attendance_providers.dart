import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/attendance_repository.dart';
import '../data/camera_permission_repository.dart';
import '../data/http_attendance_repository.dart';
import '../data/mock_attendance_repository.dart';
import '../data/permission_handler_camera_permission_repository.dart';
import '../models/attendance.dart';

/// 기본값은 실제 백엔드 연동이다. `USE_MOCK_ATTENDANCE=true`(디버그 빌드
/// 한정)로 켜면 백엔드 없이도 QR 발급·스캔 결과 분기를 재현할 수 있다.
final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAttendance) {
    return MockAttendanceRepository();
  }
  return HttpAttendanceRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'attendanceRepositoryProvider');

/// 카메라 권한은 백엔드 여부와 무관한 기기 기능이라, 다른 Repository와 달리
/// 실제 구현이 기본값이다. 위젯 테스트에서는 반드시 Mock으로 override한다.
final cameraPermissionRepositoryProvider = Provider<CameraPermissionRepository>(
  (ref) => PermissionHandlerCameraPermissionRepository(),
  name: 'cameraPermissionRepositoryProvider',
);

final cameraPermissionStatusProvider =
    AsyncNotifierProvider<CameraPermissionStatusController, CameraPermissionStatus>(
      CameraPermissionStatusController.new,
      name: 'cameraPermissionStatusProvider',
    );

class CameraPermissionStatusController extends AsyncNotifier<CameraPermissionStatus> {
  @override
  Future<CameraPermissionStatus> build() =>
      ref.watch(cameraPermissionRepositoryProvider).checkStatus();

  Future<void> requestPermission() async {
    final repository = ref.read(cameraPermissionRepositoryProvider);
    state = await AsyncValue.guard(repository.request);
  }

  Future<void> openSettings() async {
    await ref.read(cameraPermissionRepositoryProvider).openSettings();
    ref.invalidateSelf();
  }
}

/// 고용주 QR 표시 화면용 토큰. (scheduleId, stage) 조합별로 캐시된다.
final employerQrTokenProvider =
    FutureProvider.family<String, ({String scheduleId, AttendanceStage stage})>((
      ref,
      request,
    ) {
      final repository = ref.watch(attendanceRepositoryProvider);
      return repository.issueQrToken(
        scheduleId: request.scheduleId,
        stage: request.stage,
      );
    });
