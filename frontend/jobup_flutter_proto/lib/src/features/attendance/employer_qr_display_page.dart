import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
                      const Text('QR을 발급하지 못했어요.'),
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
