@Skip('목업 문구 결합 — CI 제외. 로컬: --run-skipped')
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:jobup_flutter_proto/src/features/attendance/data/attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/mock_attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/mock_camera_permission_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/models/attendance.dart';
import 'package:jobup_flutter_proto/src/features/attendance/providers/attendance_providers.dart';

import 'debug_test_harness.dart';

void main() {
  group('출퇴근 QR 인증 흐름 (근로자)', () {
    testWidgets('출근 안내에서 권한을 허용하고 정상 스캔하면 성공 화면으로 이동한다', (tester) async {
      await pumpDebugApp(
        tester,
        buildScope: (baseScope) => ProviderScope(
          overrides: [
            ...baseScope.overrides,
            cameraPermissionRepositoryProvider.overrideWithValue(
              MockCameraPermissionRepository(),
            ),
            // 위젯 테스트에는 카메라 플러그인이 없으므로 실제 프리뷰를 끄고
            // 시뮬레이션 버튼으로 흐름을 검증한다.
            qrCameraEnabledProvider.overrideWithValue(false),
          ],
          child: baseScope.child,
        ),
      );

      await debugStep(tester, '내 일정 탭 이동', () async {
        await tester.tap(find.text('내 일정').last);
      });

      await debugStep(tester, '출근 인증하기 열기', () async {
        await tapVisible(tester, find.text('출근 인증하기'));
      });
      expect(find.text('출근 인증'), findsOneWidget);

      await debugStep(tester, '카메라 권한 허용', () async {
        await tester.tap(find.text('카메라 권한 허용하기'));
      });

      await debugStep(tester, 'QR 스캔 화면 열기', () async {
        await tester.tap(find.text('QR 스캔하기'));
      });
      expect(find.text('스캔 시뮬레이션'), findsOneWidget);

      await debugStep(tester, '정상 스캔', () async {
        await tester.tap(find.text('정상 스캔'));
      });
      expect(find.text('출근이 확인됐어요!'), findsOneWidget);

      await debugStep(tester, '일정으로 돌아가기', () async {
        await tester.tap(find.text('일정으로 돌아가기'));
      });
      expect(find.text('출근 인증하기'), findsOneWidget);
    });

    testWidgets('만료·다른 공고·잘못된 형식 QR은 각각의 실패 화면을 보여주고 다시 스캔할 수 있다', (
      tester,
    ) async {
      await pumpDebugApp(
        tester,
        buildScope: (baseScope) => ProviderScope(
          overrides: [
            ...baseScope.overrides,
            cameraPermissionRepositoryProvider.overrideWithValue(
              MockCameraPermissionRepository(
                initialStatus: CameraPermissionStatus.granted,
              ),
            ),
            qrCameraEnabledProvider.overrideWithValue(false),
          ],
          child: baseScope.child,
        ),
      );

      await tester.tap(find.text('내 일정').last);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('출근 인증하기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QR 스캔하기'));
      await tester.pumpAndSettle();

      // 스캔 시뮬레이션 버튼들은 정사각 미리보기 아래에 줄지어 있어
      // 글꼴을 키운 뒤로는 화면 밖에 있을 수 있다.
      await debugStep(tester, '만료된 QR 스캔', () async {
        await tapVisible(tester, find.text('만료된 QR'));
      });
      expect(find.text('QR이 만료됐어요'), findsOneWidget);

      await debugStep(tester, '다시 스캔하기로 복귀', () async {
        await tapVisible(tester, find.text('다시 스캔하기'));
      });
      expect(find.text('스캔 시뮬레이션'), findsOneWidget);

      await debugStep(tester, '다른 공고 QR 스캔', () async {
        await tapVisible(tester, find.text('다른 공고의 QR'));
      });
      expect(find.text('다른 공고의 QR이에요'), findsOneWidget);
      await tapVisible(tester, find.text('다시 스캔하기'));

      await debugStep(tester, '잘못된 형식 QR 스캔', () async {
        await tapVisible(tester, find.text('잘못된 QR 형식'));
      });
      expect(find.text('인식할 수 없는 QR이에요'), findsOneWidget);
    });

    testWidgets('같은 근무를 두 번 정상 스캔하면 두 번째는 중복 처리된다', (tester) async {
      await pumpDebugApp(
        tester,
        buildScope: (baseScope) => ProviderScope(
          overrides: [
            ...baseScope.overrides,
            cameraPermissionRepositoryProvider.overrideWithValue(
              MockCameraPermissionRepository(
                initialStatus: CameraPermissionStatus.granted,
              ),
            ),
            qrCameraEnabledProvider.overrideWithValue(false),
          ],
          child: baseScope.child,
        ),
      );

      Future<void> scanOnce() async {
        await tester.tap(find.text('내 일정').last);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('출근 인증하기'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('QR 스캔하기'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('정상 스캔'));
        await tester.pumpAndSettle();
      }

      await debugStep(tester, '첫 번째 정상 스캔', scanOnce);
      expect(find.text('출근이 확인됐어요!'), findsOneWidget);
      await tester.tap(find.text('일정으로 돌아가기'));
      await tester.pumpAndSettle();

      await debugStep(tester, '두 번째 정상 스캔(중복)', scanOnce);
      expect(find.text('이미 인증된 근무예요'), findsOneWidget);
    });

    testWidgets('스캔 처리 중 버튼을 다시 눌러도 Repository는 한 번만 호출된다', (tester) async {
      final repository = _SlowAttendanceRepository();
      await pumpDebugApp(
        tester,
        attendanceRepository: repository,
        buildScope: (baseScope) => ProviderScope(
          overrides: [
            ...baseScope.overrides,
            cameraPermissionRepositoryProvider.overrideWithValue(
              MockCameraPermissionRepository(
                initialStatus: CameraPermissionStatus.granted,
              ),
            ),
            qrCameraEnabledProvider.overrideWithValue(false),
          ],
          child: baseScope.child,
        ),
      );

      await tester.tap(find.text('내 일정').last);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('출근 인증하기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QR 스캔하기'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('정상 스캔'));
      await tester.tap(find.text('정상 스캔'));
      expect(repository.submitScanCallCount, 1, reason: '두 번째 탭은 가드되어야 한다');

      repository.releasePendingSubmit();
      await tester.pumpAndSettle();
      expect(find.text('출근이 확인됐어요!'), findsOneWidget);
    });

    testWidgets('카메라 권한이 영구 거부 상태면 설정으로 이동 버튼이 바로 보인다', (tester) async {
      await pumpDebugApp(
        tester,
        buildScope: (baseScope) => ProviderScope(
          overrides: [
            ...baseScope.overrides,
            cameraPermissionRepositoryProvider.overrideWithValue(
              MockCameraPermissionRepository(
                initialStatus: CameraPermissionStatus.permanentlyDenied,
              ),
            ),
          ],
          child: baseScope.child,
        ),
      );

      await tester.tap(find.text('내 일정').last);
      await tester.pumpAndSettle();

      await debugStep(tester, '퇴근 인증하기 열기', () async {
        await tapVisible(tester, find.text('퇴근 인증하기'));
      });

      expect(find.text('설정으로 이동'), findsOneWidget);
      expect(find.text('QR 스캔하기'), findsNothing);
    });
  });

  group('출퇴근 QR 표시 (고용주)', () {
    testWidgets('공고 상세에서 QR을 표시할 수 있다', (tester) async {
      await pumpDebugAppAsEmployer(tester);

      await debugStep(tester, '공고 상세 열기', () async {
        await tester.tap(find.text('송정동 반찬가게 포장 보조'));
      });

      await debugStep(tester, '출퇴근 QR 표시 열기', () async {
        // 상세가 길어져 버튼이 아직 만들어지지 않았을 수 있다. 보일 때까지 굴린다.
        await scrollTo(tester, find.text('출퇴근 QR 표시'));
        await tester.tap(find.text('출퇴근 QR 표시'));
      });

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.textContaining('QR-'), findsOneWidget);

      await debugStep(tester, '퇴근 QR로 전환', () async {
        await tester.tap(find.text('퇴근'));
      });
      expect(find.byType(QrImageView), findsOneWidget);
    });
  });
}

class _SlowAttendanceRepository implements AttendanceRepository {
  final _delegate = MockAttendanceRepository();
  int submitScanCallCount = 0;
  Completer<void>? _gate;

  @override
  Future<String> issueQrToken({
    required String scheduleId,
    required AttendanceStage stage,
  }) => _delegate.issueQrToken(scheduleId: scheduleId, stage: stage);

  @override
  Future<AttendanceScanOutcome> submitScan({
    required String scheduleId,
    required AttendanceStage stage,
    required String scannedValue,
  }) async {
    submitScanCallCount++;
    _gate = Completer<void>();
    await _gate!.future;
    return _delegate.submitScan(
      scheduleId: scheduleId,
      stage: stage,
      scannedValue: scannedValue,
    );
  }

  void releasePendingSubmit() => _gate?.complete();
}
