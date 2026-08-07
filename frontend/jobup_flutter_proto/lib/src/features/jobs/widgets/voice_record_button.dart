import 'dart:async';

import 'package:flutter/material.dart';

import '../../../shared/widgets/common_widgets.dart';

const voiceListeningWaveKey = ValueKey<String>('voice-listening-wave');

/// 파형 막대 개수. 오른쪽 끝이 방금 들어온 소리다.
const _barCount = 13;

/// 음성 입력 상태를 버튼 안에서 보여준다.
///
/// 듣는 중에는 실제 마이크 입력 세기([amplitudes])를 받아 파형을 그린다. 말을
/// 하면 막대가 솟고 멈추면 가라앉아, 마이크가 잡히고 있는지 눈으로 알 수 있다.
///
/// 움직이는 것은 파형뿐이다. 글자까지 흔들면 읽기 어렵고, 특히 눈이 불편한
/// 사용자에게는 글자가 떨리는 것으로만 보인다.
class VoiceRecordButton extends StatefulWidget {
  const VoiceRecordButton({
    super.key,
    required this.isListening,
    this.isProcessing = false,
    this.amplitudes,
    required this.onPressed,
  });

  final bool isListening;
  final bool isProcessing;

  /// 마이크 입력 세기(0~1). 듣는 중에만 구독한다.
  final Stream<double>? amplitudes;

  final VoidCallback? onPressed;

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton> {
  StreamSubscription<double>? _subscription;
  List<double> _levels = List<double>.filled(_barCount, 0);
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _syncSubscription();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void didUpdateWidget(covariant VoiceRecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isListening != widget.isListening ||
        oldWidget.amplitudes != widget.amplitudes) {
      _syncSubscription();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _syncSubscription() {
    _subscription?.cancel();
    _subscription = null;

    if (!widget.isListening) {
      _levels = List<double>.filled(_barCount, 0);
      return;
    }

    final amplitudes = widget.amplitudes;
    if (amplitudes == null) return;
    _subscription = amplitudes.listen(_pushLevel);
  }

  /// 새 세기를 오른쪽 끝에 밀어 넣는다. 왼쪽으로 흘러가며 지나간 소리가 된다.
  void _pushLevel(double level) {
    if (!mounted) return;
    setState(() {
      _levels = [..._levels.skip(1), level.clamp(0.0, 1.0)];
    });
  }

  @override
  Widget build(BuildContext context) {
    final isListening = widget.isListening;
    final isProcessing = widget.isProcessing;

    return Semantics(
      button: true,
      label: isProcessing
          // 화면 낭독기에는 줄바꿈 걱정이 없으므로 뜻이 분명한 문장을 준다.
          ? '음성을 글로 바꾸는 중'
          : isListening
          ? '음성 듣기 중지'
          : '음성 듣기 시작',
      child: FilledButton(
        onPressed: widget.onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 68),
          textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: isProcessing
              ? Row(
                  key: const ValueKey<String>('voice-record-processing'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // 돌아가는 표시가 이미 "처리 중"을 말하므로 글자는 짧게
                    // 둔다. 글자 배율 상한(1.8배)에서는 그래도 두 줄이 되는데,
                    // 그때 '있어 / 요…'로 잘리지 않게 낱말을 묶어 둔다.
                    Flexible(child: Text(keepWordsWhole('글로 옮기고 있어요…'))),
                  ],
                )
              : isListening
              ? Row(
                  key: const ValueKey<String>('voice-record-listening'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 파형만 다시 그린다. 글자는 이 밖에 있어 흔들리지 않는다.
                    RepaintBoundary(
                      child: CustomPaint(
                        key: voiceListeningWaveKey,
                        size: const Size(64, 32),
                        painter: VoiceWavePainter(
                          levels: _reducedMotion
                              ? List<double>.filled(_barCount, 0.35)
                              : _levels,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text('듣고 있어요…'),
                  ],
                )
              : const Row(
                  key: ValueKey<String>('voice-record-idle'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.mic, size: 26),
                    SizedBox(width: 10),
                    Text('눌러서 말하기'),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 최근 입력 세기를 막대로 그린다. 오른쪽 끝이 가장 최근이다.
class VoiceWavePainter extends CustomPainter {
  const VoiceWavePainter({required this.levels});

  final List<double> levels;

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty) return;

    final paint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;

    final gap = levels.length > 1 ? size.width / (levels.length - 1) : 0.0;
    final centerY = size.height / 2;
    // 소리가 없어도 납작한 점은 남긴다. 완전히 비면 고장 난 것처럼 보인다.
    const minHeight = 4.0;

    for (var index = 0; index < levels.length; index++) {
      final height = minHeight + levels[index] * (size.height - minHeight);
      final x = index * gap;
      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant VoiceWavePainter oldDelegate) =>
      !_sameLevels(oldDelegate.levels, levels);

  static bool _sameLevels(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var index = 0; index < a.length; index++) {
      if (a[index] != b[index]) return false;
    }
    return true;
  }
}
