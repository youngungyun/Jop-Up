import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/mock_attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/mock_camera_permission_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/models/attendance.dart';
import 'package:jobup_flutter_proto/src/features/attendance/providers/attendance_providers.dart';

void main() {
  group('MockAttendanceRepository', () {
    test('QR 토큰을 발급한다', () async {
      final repository = MockAttendanceRepository();
      final token = await repository.issueQrToken(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkIn,
      );
      expect(token, isNotEmpty);
    });

    test('시뮬레이션 값에 따라 결과가 갈린다', () async {
      final repository = MockAttendanceRepository();

      Future<AttendanceScanOutcome> scan(String value) => repository.submitScan(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkIn,
        scannedValue: value,
      );

      expect(await scan(mockScanExpiredValue), AttendanceScanOutcome.expiredQr);
      expect(await scan(mockScanWrongPostingValue), AttendanceScanOutcome.wrongPosting);
      expect(await scan(mockScanInvalidFormatValue), AttendanceScanOutcome.invalidFormat);
      expect(await scan('아무값'), AttendanceScanOutcome.invalidFormat);
    });

    test('같은 (일정, 단계)에 정상 스캔을 두 번 제출하면 두 번째는 중복 처리된다', () async {
      final repository = MockAttendanceRepository();

      Future<AttendanceScanOutcome> scan() => repository.submitScan(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkIn,
        scannedValue: mockScanValidValue,
      );

      expect(await scan(), AttendanceScanOutcome.success);
      expect(await scan(), AttendanceScanOutcome.duplicate);
    });

    test('단계가 다르면 같은 일정이어도 별도로 성공 처리된다', () async {
      final repository = MockAttendanceRepository();

      final checkIn = await repository.submitScan(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkIn,
        scannedValue: mockScanValidValue,
      );
      final checkOut = await repository.submitScan(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkOut,
        scannedValue: mockScanValidValue,
      );

      expect(checkIn, AttendanceScanOutcome.success);
      expect(checkOut, AttendanceScanOutcome.success);
    });
  });

  group('CameraPermissionStatusController', () {
    test('초기 상태는 Repository의 checkStatus를 따른다', () async {
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(
            MockCameraPermissionRepository(
              initialStatus: CameraPermissionStatus.denied,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final status = await container.read(cameraPermissionStatusProvider.future);
      expect(status, CameraPermissionStatus.denied);
    });

    test('requestPermission은 Repository의 request 결과로 상태를 갱신한다', () async {
      final repository = MockCameraPermissionRepository()
        ..nextRequestResult = CameraPermissionStatus.granted;
      final container = ProviderContainer(
        overrides: [cameraPermissionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(cameraPermissionStatusProvider.future);

      await container.read(cameraPermissionStatusProvider.notifier).requestPermission();

      expect(
        container.read(cameraPermissionStatusProvider).value,
        CameraPermissionStatus.granted,
      );
    });

    test('permanentlyDenied 상태에서 openSettings 이후 granted로 갱신된다', () async {
      final repository = MockCameraPermissionRepository(
        initialStatus: CameraPermissionStatus.permanentlyDenied,
      );
      final container = ProviderContainer(
        overrides: [cameraPermissionRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      await container.read(cameraPermissionStatusProvider.future);

      await container.read(cameraPermissionStatusProvider.notifier).openSettings();
      final status = await container.read(cameraPermissionStatusProvider.future);

      expect(status, CameraPermissionStatus.granted);
    });
  });

  test('employerQrTokenProvider는 (일정, 단계) 조합별로 토큰을 발급한다', () async {
    final container = ProviderContainer(
      overrides: [attendanceRepositoryProvider.overrideWithValue(MockAttendanceRepository())],
    );
    addTearDown(container.dispose);

    final token = await container.read(
      employerQrTokenProvider((
        scheduleId: 'posting-1',
        stage: AttendanceStage.checkIn,
      )).future,
    );

    expect(token, isNotEmpty);
  });
}
