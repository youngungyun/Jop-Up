import 'dart:math' as math;

import 'package:flutter/material.dart';

enum VoiceAssistantState { idle, listening, searching, answering, apology }

extension VoiceAssistantStatePresentation on VoiceAssistantState {
  String get assetPath => switch (this) {
    VoiceAssistantState.idle => 'assets/images/jobup_ai_secretary_idle.png',
    VoiceAssistantState.listening =>
      'assets/images/jobup_ai_secretary_listening.png',
    VoiceAssistantState.searching =>
      'assets/images/jobup_ai_secretary_searching.png',
    VoiceAssistantState.answering =>
      'assets/images/jobup_ai_secretary_answering.png',
    VoiceAssistantState.apology =>
      'assets/images/jobup_ai_secretary_apology.png',
  };

  String get message => switch (this) {
    VoiceAssistantState.idle => '무엇을 도와드릴까요?',
    VoiceAssistantState.listening => '말씀을 듣고 있어요',
    VoiceAssistantState.searching => '일자리를 찾고 있어요',
    VoiceAssistantState.answering => '찾은 결과를 알려드릴게요',
    VoiceAssistantState.apology => '죄송해요. 결과를 찾지 못했어요',
  };

  String get previewLabel => switch (this) {
    VoiceAssistantState.idle => '대기',
    VoiceAssistantState.listening => '듣기',
    VoiceAssistantState.searching => '검색',
    VoiceAssistantState.answering => '답변',
    VoiceAssistantState.apology => '사과',
  };

  ValueKey<String> get imageKey =>
      ValueKey<String>('voice-assistant-image-$name');

  ValueKey<String> get previewKey =>
      ValueKey<String>('voice-assistant-preview-$name');
}

class VoiceAssistantMascot extends StatefulWidget {
  const VoiceAssistantMascot({
    super.key,
    required this.state,
    this.width = 190,
  });

  final VoiceAssistantState state;
  final double width;

  @override
  State<VoiceAssistantMascot> createState() => _VoiceAssistantMascotState();
}

class _VoiceAssistantMascotState extends State<VoiceAssistantMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant VoiceAssistantMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Semantics(
      image: true,
      liveRegion: true,
      label: widget.state.message,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: widget.width * 1.16,
            child: AnimatedSwitcher(
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1).animate(animation),
                  child: child,
                ),
              ),
              child: AnimatedBuilder(
                key: widget.state.imageKey,
                animation: _controller,
                builder: (context, child) {
                  if (reducedMotion) return child!;
                  return _MotionTransform(
                    state: widget.state,
                    progress: _controller.value,
                    child: child!,
                  );
                },
                child: ExcludeSemantics(
                  child: Image.asset(
                    widget.state.assetPath,
                    width: widget.width,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 200),
            child: Text(
              widget.state.message,
              key: ValueKey<String>(widget.state.message),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _MotionTransform extends StatelessWidget {
  const _MotionTransform({
    required this.state,
    required this.progress,
    required this.child,
  });

  final VoiceAssistantState state;
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final wave = math.sin(math.pi * Curves.easeInOut.transform(progress));
    final (offsetY, angle, scaleX, scaleY) = switch (state) {
      VoiceAssistantState.idle => (
        -4 * wave,
        0.012 * wave,
        1.0,
        1 + 0.02 * wave,
      ),
      VoiceAssistantState.listening => (
        -3 * wave,
        -0.025 * wave,
        1 + 0.018 * wave,
        1 + 0.018 * wave,
      ),
      VoiceAssistantState.searching => (-2 * wave, 0.018 * wave, 1.0, 1.0),
      VoiceAssistantState.answering => (
        10 * (1 - Curves.easeOutBack.transform(progress)),
        0.0,
        0.92 + 0.08 * Curves.easeOutBack.transform(progress),
        0.92 + 0.08 * Curves.easeOutBack.transform(progress),
      ),
      VoiceAssistantState.apology => (
        4 * wave,
        0.0,
        1 + 0.015 * wave,
        1 - 0.045 * wave,
      ),
    };

    return Transform.translate(
      offset: Offset(0, offsetY),
      child: Transform.rotate(
        angle: angle,
        alignment: Alignment.bottomCenter,
        child: Transform.scale(
          scaleX: scaleX,
          scaleY: scaleY,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
    );
  }
}
