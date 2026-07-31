import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

const voiceListeningWaveKey = ValueKey<String>('voice-listening-wave');

/// 음성 입력 상태를 버튼 안의 살아 있는 파형으로 보여준다.
///
/// 실제 녹음 시작·종료 상태는 부모가 관리하고, 이 위젯은 [isListening]에 맞춰
/// 시각 피드백만 담당한다. 반복 모션은 짧은 진입 모션 뒤 시작해서 위젯 테스트의
/// settle과 충돌하지 않으며, 접근성 설정에서 애니메이션을 끄면 정지 파형을 쓴다.
class VoiceRecordButton extends StatefulWidget {
  const VoiceRecordButton({
    super.key,
    required this.isListening,
    this.isProcessing = false,
    required this.onPressed,
  });

  final bool isListening;
  final bool isProcessing;
  final VoidCallback? onPressed;

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _repeatTimer;
  bool? _reducedMotion;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reducedMotion != reducedMotion) {
      _reducedMotion = reducedMotion;
      _syncAnimation();
    }
  }

  @override
  void didUpdateWidget(covariant VoiceRecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isListening != widget.isListening) {
      _syncAnimation();
    }
  }

  @override
  void dispose() {
    _repeatTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _syncAnimation() {
    _repeatTimer?.cancel();
    _controller
      ..stop()
      ..reset();
    if (!widget.isListening || _reducedMotion != false) return;

    _controller.forward();
    _repeatTimer = Timer(const Duration(milliseconds: 420), () {
      if (!mounted || !widget.isListening || _reducedMotion != false) return;
      _controller.repeat(period: const Duration(milliseconds: 920));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.isListening;
    final isProcessing = widget.isProcessing;
    return Semantics(
      button: true,
      label: isProcessing
          ? '음성을 글로 바꾸는 중'
          : isListening
          ? '음성 듣기 중지'
          : '음성 듣기 시작',
      child: FilledButton(
        onPressed: widget.onPressed,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: isProcessing
              ? const Row(
                  key: ValueKey<String>('voice-record-processing'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 9),
                    Text('음성을 글로 바꾸고 있어요…'),
                  ],
                )
              : isListening
              ? AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final progress = _reducedMotion == true
                        ? 0.35
                        : _controller.value;
                    final pulse = 1 + math.sin(progress * math.pi * 2) * 0.035;
                    return Transform.scale(
                      key: voiceListeningWaveKey,
                      scale: pulse,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CustomPaint(
                            size: const Size(34, 22),
                            painter: _VoiceWavePainter(progress: progress),
                          ),
                          const SizedBox(width: 9),
                          const Text('듣고 있어요…'),
                        ],
                      ),
                    );
                  },
                )
              : const Row(
                  key: ValueKey<String>('voice-record-idle'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mic),
                    SizedBox(width: 8),
                    Text('눌러서 말하기'),
                  ],
                ),
        ),
      ),
    );
  }
}

class _VoiceWavePainter extends CustomPainter {
  const _VoiceWavePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    const barCount = 7;
    final gap = size.width / (barCount - 1);

    for (var index = 0; index < barCount; index++) {
      final primary = math.sin(progress * math.pi * 2 + index * math.pi * 0.58);
      final secondary = math.sin(
        progress * math.pi * 4.2 - index * math.pi * 0.31,
      );
      final energy = (primary * 0.68 + secondary * 0.32).abs();
      final centerWeight = 1 - ((index - 3).abs() / 7);
      final height = 4 + energy * 12 * centerWeight;
      final x = index * gap;
      final centerY = size.height / 2;
      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceWavePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
