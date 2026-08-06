import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/app_theme.dart';
import '../schedule/providers/schedule_providers.dart';
import '../settlement/providers/settlement_providers.dart';
import 'attendance_result_page.dart';
import 'data/attendance_repository.dart';
import 'models/attendance.dart';
import 'providers/attendance_providers.dart';

/// 근로자 QR 스캔 화면.
///
/// 실제 카메라(mobile_scanner)로 현장 QR을 읽어 출/퇴근을 인증한다. QR을
/// 인식하면 그 값을 서버로 보내고 결과 화면으로 넘어간다. 디버그 빌드에서는
/// 카메라 없이도 각 결과 분기를 확인할 수 있도록 시뮬레이션·코드 입력을 함께 둔다.
class QrScanPage extends ConsumerStatefulWidget {
  const QrScanPage({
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

  /// 퇴근 완료 영수증에 쓸 근무 시간·총 지급액 문구. 결과 화면으로 그대로 넘긴다.
  final String? workTimeLabel;
  final String? payLabel;

  @override
  ConsumerState<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends ConsumerState<QrScanPage> {
  bool _submitting = false;

  /// 실제 카메라를 쓸지. 위젯 테스트는 [qrCameraEnabledProvider]를 false로 꺼
  /// 스캐너를 만들지 않는다(네이티브 플러그인이 없어서다).
  late final bool _cameraEnabled;

  /// 카메라 프리뷰 컨트롤러. 카메라를 끈 경우(테스트)에는 만들지 않는다.
  MobileScannerController? _scannerController;

  /// 카메라 스캔이 붙기 전 흐름 확인용으로 두던 코드 직접 입력. 디버그 전용.
  final _codeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cameraEnabled = ref.read(qrCameraEnabledProvider);
    if (_cameraEnabled) {
      _scannerController = MobileScannerController();
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    // 컨트롤러를 직접 넘겼으므로(위젯이 아니라) 여기서 해제한다.
    _scannerController?.dispose();
    super.dispose();
  }

  /// 카메라가 QR을 읽을 때마다 호출된다. 처리 중이면 무시하고, 처음 읽은 값만
  /// 서버로 보낸다.
  void _onDetect(BarcodeCapture capture) {
    if (_submitting) return;
    String? code;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.isNotEmpty) {
        code = value;
        break;
      }
    }
    if (code == null) return;
    _submit(code);
  }

  void _submitEnteredCode(String rawCode) {
    final code = rawCode.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증할 코드를 입력해 주세요.')),
      );
      return;
    }
    _submit(code);
  }

  Future<void> _submit(String scannedValue) async {
    if (_submitting) {
      debugPrint('[Attendance] 스캔 중복 제출 무시');
      return;
    }
    setState(() => _submitting = true);
    // 결과 화면이 떠 있는 동안에는 카메라를 멈춰, 같은 QR이 계속 다시 인식되어
    // 결과 화면이 반복해서 열리는 것을 막는다.
    await _stopCamera();
    try {
      final outcome = await ref
          .read(attendanceRepositoryProvider)
          .submitScan(
            scheduleId: widget.scheduleId,
            stage: widget.stage,
            scannedValue: scannedValue,
          );
      if (!mounted) return;
      // 출근/퇴근 인증이 성공하면 일정·정산을 다시 불러온다. 돌아왔을 때 출근
      // 버튼 상태(연두·비활성)와 완료/진행중 카드가 최신으로 반영되게 한다.
      if (outcome == AttendanceScanOutcome.success) {
        ref.invalidate(confirmedSchedulesProvider);
        ref.invalidate(settlementSummaryProvider);
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AttendanceResultPage(
            scheduleId: widget.scheduleId,
            scheduleTitle: widget.scheduleTitle,
            stage: widget.stage,
            outcome: outcome,
            workTimeLabel: widget.workTimeLabel,
            payLabel: widget.payLabel,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
        // 결과 화면에서 '다시 스캔하기'로 돌아왔을 때 다시 읽을 수 있게 재개한다.
        await _startCamera();
      }
    }
  }

  // 카메라 제어는 실패해도 인증 흐름을 막지 않도록 예외를 삼킨다(테스트 환경엔
  // 카메라 플러그인이 없다).
  Future<void> _stopCamera() async {
    try {
      await _scannerController?.stop();
    } catch (_) {}
  }

  Future<void> _startCamera() async {
    try {
      await _scannerController?.start();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.stage.label} QR 스캔')),
    body: SafeArea(
      // 정사각 미리보기 + 버튼은 글꼴을 키우거나 작은 기기에 오면 화면 높이를
      // 넘긴다. 넘치면 잘리지 않고 스크롤되도록 둔다.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizing.pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(aspectRatio: 1, child: _preview()),
            const SizedBox(height: 12),
            const Text(
              '현장에 표시된 QR을 카메라 화면 안에 맞춰주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
            // 카메라 없이 흐름을 확인하는 시뮬레이션·코드 입력은 디버그 빌드에만
            // 노출한다. 실제 사용자는 카메라로만 인증한다.
            if (kDebugMode) ...[
              const SizedBox(height: 24),
              Text('스캔 시뮬레이션', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              const Text(
                '카메라 없이 아래 버튼으로 스캔 결과를 재현할 수 있어요.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _submitting
                    ? null
                    : () => _submit(mockScanValidValue),
                child: const Text('정상 스캔'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => _submit(mockScanExpiredValue),
                child: const Text('만료된 QR'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => _submit(mockScanWrongPostingValue),
                child: const Text('다른 공고의 QR'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _submitting
                    ? null
                    : () => _submit(mockScanInvalidFormatValue),
                child: const Text('잘못된 QR 형식'),
              ),
              const SizedBox(height: 24),
              Text(
                '코드로 직접 인증 (테스트)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              const Text(
                '고용주 QR 화면에 표시된 코드 문자열을 붙여넣어 실제 서버로 인증해요.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _codeController,
                enabled: !_submitting,
                autocorrect: false,
                enableSuggestions: false,
                decoration: const InputDecoration(
                  labelText: '출퇴근 코드',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: _submitting ? null : _submitEnteredCode,
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _submitting
                    ? null
                    : () => _submitEnteredCode(_codeController.text),
                child: Text('이 코드로 ${widget.stage.label} 인증'),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  /// 정사각 카메라 프리뷰. 카메라를 끈 경우(테스트)에는 안내용 자리 박스를 둔다.
  Widget _preview() {
    final controller = _scannerController;
    if (!_cameraEnabled || controller == null) {
      return _previewFrame(
        child: Center(
          child: _submitting
              ? const CircularProgressIndicator(color: Colors.white)
              : const Icon(
                  Icons.qr_code_scanner,
                  color: Colors.white54,
                  size: 72,
                ),
        ),
      );
    }
    return _previewFrame(
      child: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '카메라를 열 수 없어요.\n권한을 확인하거나 잠시 후 다시 시도해 주세요.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          ),
          // 조준 가이드 프레임.
          IgnorePointer(
            child: Center(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white70, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          if (_submitting)
            const ColoredBox(
              color: Colors.black54,
              child: Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _previewFrame({required Widget child}) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: ColoredBox(color: Colors.black87, child: child),
  );
}
