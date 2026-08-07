import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'models/attendance.dart';
import 'providers/attendance_providers.dart';
import 'qr_scan_page.dart';

/// 출근/퇴근 QR 스캔 전 안내 화면. 카메라 권한을 요청하기 전에 사용자에게
/// 먼저 설명을 보여주고, 권한 상태에 따라 다음 동작을 분기한다.
class AttendanceInfoPage extends ConsumerWidget {
  const AttendanceInfoPage({
    super.key,
    required this.scheduleId,
    required this.scheduleTitle,
    required this.stage,
    this.workTimeLabel,
    this.payLabel,
  });

  final String scheduleId;
  final String scheduleTitle;
  final AttendanceStage stage;

  /// 퇴근 완료 영수증에 쓸 근무 시간·총 지급액 문구. 스캔 화면으로 그대로 넘긴다.
  final String? workTimeLabel;
  final String? payLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissionState = ref.watch(cameraPermissionStatusProvider);

    return Scaffold(
      appBar: AppBar(title: Text('${stage.label} 인증 안내')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: permissionState.when(
            data: (status) => _InfoBody(
              scheduleId: scheduleId,
              scheduleTitle: scheduleTitle,
              stage: stage,
              status: status,
              workTimeLabel: workTimeLabel,
              payLabel: payLabel,
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('권한 상태를 확인하지 못했어요.'),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => ref.invalidate(cameraPermissionStatusProvider),
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBody extends ConsumerWidget {
  const _InfoBody({
    required this.scheduleId,
    required this.scheduleTitle,
    required this.stage,
    required this.status,
    this.workTimeLabel,
    this.payLabel,
  });

  final String scheduleId;
  final String scheduleTitle;
  final AttendanceStage stage;
  final CameraPermissionStatus status;
  final String? workTimeLabel;
  final String? payLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(cameraPermissionStatusProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.qr_code_scanner, size: 56, color: blue),
        const SizedBox(height: 16),
        Text(
          '${stage.label} 인증',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(scheduleTitle, style: const TextStyle(color: muted)),
        const SizedBox(height: 16),
        Text(
          '${stage.label}을 인증하려면 현장의 QR을 스캔해야 해요. 스캔에는 카메라 접근 권한이 필요해요.',
          style: const TextStyle(height: 1.5),
        ),
        const SizedBox(height: 28),
        ..._actionsFor(context, status, notifier),
      ],
    );
  }

  List<Widget> _actionsFor(
    BuildContext context,
    CameraPermissionStatus status,
    CameraPermissionStatusController notifier,
  ) {
    switch (status) {
      case CameraPermissionStatus.granted:
        return [
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QrScanPage(
                  scheduleId: scheduleId,
                  scheduleTitle: scheduleTitle,
                  stage: stage,
                  workTimeLabel: workTimeLabel,
                  payLabel: payLabel,
                ),
              ),
            ),
            child: const Text('QR 스캔하기'),
          ),
        ];
      case CameraPermissionStatus.notRequested:
        return [
          FilledButton(
            onPressed: notifier.requestPermission,
            child: const Text('카메라 권한 허용하기'),
          ),
        ];
      case CameraPermissionStatus.denied:
        return [
          const Text(
            '카메라 권한이 거부됐어요. 권한을 허용해야 QR을 스캔할 수 있어요.',
            style: TextStyle(color: Color(0xFFBA1A1A)),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: notifier.requestPermission,
            child: const Text('카메라 권한 다시 요청하기'),
          ),
        ];
      case CameraPermissionStatus.permanentlyDenied:
        return [
          const Text(
            '카메라 권한이 계속 거부되어 있어요. 설정 화면에서 직접 허용해야 해요.',
            style: TextStyle(color: Color(0xFFBA1A1A)),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: notifier.openSettings,
            child: const Text('설정으로 이동'),
          ),
        ];
    }
  }
}
