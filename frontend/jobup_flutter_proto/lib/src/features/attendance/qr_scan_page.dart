import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import 'attendance_result_page.dart';
import 'data/attendance_repository.dart';
import 'models/attendance.dart';
import 'providers/attendance_providers.dart';

/// 근로자 QR 스캔 화면.
///
/// 실제 카메라 프리뷰는 아직 붙이지 않았다(문서에 따라 백엔드·QR 발급
/// 방식이 확정되기 전까지 보류). 대신 카메라 화면처럼 생긴 영역과 함께
/// "스캔 시뮬레이션" 버튼을 두어, 실제 카메라를 붙이기 전까지 각 결과
/// 분기(정상/만료/다른 공고/잘못된 형식)를 검증할 수 있게 한다.
class QrScanPage extends ConsumerStatefulWidget {
  const QrScanPage({
    super.key,
    required this.scheduleId,
    required this.scheduleTitle,
    required this.stage,
  });

  final String scheduleId;
  final String scheduleTitle;
  final AttendanceStage stage;

  @override
  ConsumerState<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends ConsumerState<QrScanPage> {
  bool _submitting = false;

  /// 카메라 스캔이 붙기 전까지, 고용주 QR 아래에 표시된 code 문자열을 직접
  /// 입력해 출/퇴근을 인증해 보기 위한 임시 입력. 디버그 빌드에서만 노출한다.
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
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
    try {
      final outcome = await ref
          .read(attendanceRepositoryProvider)
          .submitScan(
            scheduleId: widget.scheduleId,
            stage: widget.stage,
            scannedValue: scannedValue,
          );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AttendanceResultPage(
            scheduleId: widget.scheduleId,
            scheduleTitle: widget.scheduleTitle,
            stage: widget.stage,
            outcome: outcome,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.stage.label} QR 스캔')),
    body: SafeArea(
      // 정사각 미리보기 + 버튼 4개는 글꼴을 키우거나 작은 기기에 오면
      // 화면 높이를 넘긴다. 넘치면 잘리지 않고 스크롤되도록 둔다.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizing.pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: _submitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Icon(
                          Icons.qr_code_scanner,
                          color: Colors.white54,
                          size: 72,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '현장에 표시된 QR을 카메라 화면 안에 맞춰주세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 24),
            Text('스캔 시뮬레이션', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            const Text(
              '카메라 연동 전까지 아래 버튼으로 스캔 결과를 재현할 수 있어요.',
              style: TextStyle(color: muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : () => _submit(mockScanValidValue),
              child: const Text('정상 스캔'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _submitting ? null : () => _submit(mockScanExpiredValue),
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
            // 카메라 스캔이 붙기 전까지, 고용주 화면 QR 아래에 보이는 code
            // 문자열을 직접 입력해 실제 서버로 출/퇴근을 인증해 보는 테스트 경로.
            if (kDebugMode) ...[
              const SizedBox(height: 24),
              Text('코드로 직접 인증 (테스트)', style: Theme.of(context).textTheme.titleSmall),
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
}
