import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_theme.dart';
import 'models/attendance.dart';
import 'providers/attendance_providers.dart';

/// 고용주가 현장에 보여줄 출근/퇴근 QR 화면.
class EmployerQrDisplayPage extends ConsumerStatefulWidget {
  const EmployerQrDisplayPage({
    super.key,
    required this.postingId,
    required this.postingTitle,
  });

  final String postingId;
  final String postingTitle;

  @override
  ConsumerState<EmployerQrDisplayPage> createState() => _EmployerQrDisplayPageState();
}

class _EmployerQrDisplayPageState extends ConsumerState<EmployerQrDisplayPage> {
  AttendanceStage _stage = AttendanceStage.checkIn;

  @override
  Widget build(BuildContext context) {
    final tokenState = ref.watch(
      employerQrTokenProvider((scheduleId: widget.postingId, stage: _stage)),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('출퇴근 QR 표시')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(widget.postingTitle, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              const Text(
                '근로자가 이 화면의 QR을 스캔하면 출근·퇴근이 인증돼요.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 20),
              SegmentedButton<AttendanceStage>(
                segments: AttendanceStage.values
                    .map((stage) => ButtonSegment(value: stage, label: Text(stage.label)))
                    .toList(),
                selected: {_stage},
                onSelectionChanged: (selection) => setState(() => _stage = selection.first),
              ),
              const SizedBox(height: 28),
              Center(
                child: tokenState.when(
                  data: (token) => Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: QrImageView(
                          data: token,
                          size: 220,
                          semanticsLabel: '${_stage.label} QR 코드',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        token,
                        style: const TextStyle(fontSize: 11, color: muted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, stackTrace) => Column(
                    children: [
                      Text(
                        _friendlyErrorMessage(error),
                        textAlign: TextAlign.center,
                      ),
                      // 실제 사유(상태코드·서버 메시지)는 디버그 빌드에서만 노출한다.
                      // 연결 실패(타임아웃)·403(내 공고 아님)·404·500(코드 미생성)을
                      // 화면에서 바로 구분해 원인을 좁히기 위한 진단 정보다.
                      if (kDebugMode) ...[
                        const SizedBox(height: 8),
                        Text(
                          _debugErrorDetail(error),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                      ],
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => ref.invalidate(
                          employerQrTokenProvider((
                            scheduleId: widget.postingId,
                            stage: _stage,
                          )),
                        ),
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 사용자에게 보여줄 발급 실패 문구. 상태코드별로 다음 행동이 달라지므로
/// 가능한 한 구체적으로 안내한다.
String _friendlyErrorMessage(Object error) {
  if (error is ApiException) {
    return switch (error.statusCode) {
      403 => '본인이 등록한 공고만 QR을 발급할 수 있어요.',
      404 => '공고를 찾을 수 없어요. 목록을 새로고침해 주세요.',
      // 서버 오류(예: 이 공고에 출퇴근 코드가 아직 없음)
      final int code when code >= 500 => 'QR을 발급하지 못했어요. 잠시 후 다시 시도해 주세요.',
      // 상태코드가 없으면 대개 연결 실패·타임아웃이다.
      null => '서버에 연결하지 못했어요. 네트워크를 확인한 뒤 다시 시도해 주세요.',
      _ => 'QR을 발급하지 못했어요.',
    };
  }
  return 'QR을 발급하지 못했어요.';
}

/// 디버그 빌드에서만 노출하는 진단 문자열(상태코드·서버 메시지).
String _debugErrorDetail(Object error) {
  if (error is ApiException) {
    final status = error.statusCode?.toString() ?? '연결 실패';
    return '[$status] ${error.message}';
  }
  return error.toString();
}
