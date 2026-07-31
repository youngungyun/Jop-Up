import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../jobs/widgets/voice_assistant_mascot.dart';
import '../models/profile_tutorial_step.dart';
import '../providers/profile_tutorial_providers.dart';

/// 안내 말풍선을 테스트에서 집기 위한 키.
ValueKey<String> profileTutorialBubbleKey(ProfileTutorialStep step) =>
    ValueKey('profile-tutorial-bubble-${step.keySuffix}');

const profileTutorialNextKey = ValueKey('profile-tutorial-next');
const profileTutorialSkipKey = ValueKey('profile-tutorial-skip');
const profileTutorialActionKey = ValueKey('profile-tutorial-action');

/// 안내가 떠 있는 동안 프로필 목록 아래에 더해 두는 여백.
///
/// 목록 끝에 가까운 항목은 더 굴릴 자리가 없어 화면 위쪽까지 올라오지 못한다.
/// 그러면 말풍선이 들어갈 자리가 없어 화면 밖으로 밀린다. 안내 중에만 바닥을
/// 늘려 어느 항목이든 같은 높이로 올라오게 한다.
const profileTutorialListBottomPadding = 420.0;

/// 프로필 등록 안내. 짚어 주는 항목만 밝게 두고 나머지를 덮는다.
///
/// 화면을 덮는 막에 구멍을 뚫는 방식이라, 밝게 남는 부분은 실제 카드가 그대로
/// 비쳐 보인다. 카드를 복제해 위에 다시 그리면 목록이 갱신될 때 원본과 어긋난다.
class ProfileTutorialOverlay extends ConsumerStatefulWidget {
  const ProfileTutorialOverlay({super.key, required this.targetKeys});

  /// 항목별로 스포트라이트를 씌울 위젯의 키.
  final Map<ProfileTutorialStep, GlobalKey> targetKeys;

  @override
  ConsumerState<ProfileTutorialOverlay> createState() =>
      _ProfileTutorialOverlayState();
}

class _ProfileTutorialOverlayState
    extends ConsumerState<ProfileTutorialOverlay> {
  Rect? _hole;
  ProfileTutorialStep? _resolvedStep;

  /// 목록을 굴려 [targetContext]의 위젯을 뷰포트 위쪽 [_targetAlignment] 자리에
  /// 놓는다. 이미 보이는 위젯도 옮긴다.
  static const _targetAlignment = 0.1;


  Future<void> _scrollTargetToTop(BuildContext targetContext) async {
    final position = Scrollable.maybeOf(targetContext)?.position;
    final box = targetContext.findRenderObject();
    if (position == null || box is! RenderBox || !box.hasSize) return;

    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;

    final target = viewport
        .getOffsetToReveal(box, _targetAlignment)
        .offset
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 1) return;

    await position.animateTo(
      target,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  /// [scroll]이 참이면 카드를 화면 위쪽으로 옮긴 뒤 구멍 자리를 잰다.
  ///
  /// 항목이 바뀔 때만 굴린다. 이미 짚고 있는 항목을 다시 잴 때까지 굴리면
  /// 사용자가 손으로 내린 화면을 앗아간다.
  Future<void> _resolveHole(
    ProfileTutorialStep step, {
    required bool scroll,
  }) async {
    final targetContext = widget.targetKeys[step]?.currentContext;
    if (targetContext == null) return;

    // 짚어 줄 카드를 화면 위쪽 같은 자리에 올려 둔다. 아래에 말풍선이 들어갈
    // 자리를 남겨야 해서다.
    //
    // Scrollable.ensureVisible은 카드가 이미 보이면 아무 일도 하지 않는다.
    // 그러면 카드가 화면 한가운데 걸린 채로 남아 말풍선이 하단 탭 밑으로
    // 밀린다. 그래서 목표 위치를 직접 계산해 옮긴다.
    if (scroll) {
      await _scrollTargetToTop(targetContext);
      if (!mounted) return;
    }

    // 스크롤이 끝나는 사이에 목록이 다시 그려졌을 수 있어 대상을 다시 찾는다.
    final settledContext = widget.targetKeys[step]?.currentContext;
    if (settledContext == null || !settledContext.mounted) return;

    final targetBox = settledContext.findRenderObject() as RenderBox?;
    final selfBox = context.findRenderObject() as RenderBox?;
    if (targetBox == null || selfBox == null) return;
    if (!targetBox.hasSize || !selfBox.hasSize) return;

    final topLeft = selfBox.globalToLocal(targetBox.localToGlobal(Offset.zero));
    final hole = topLeft & targetBox.size;
    if (_resolvedStep == step && _hole == hole) return;

    setState(() {
      _resolvedStep = step;
      _hole = hole;
    });
  }

  /// 등록 화면을 열고, 돌아오면 다음 항목으로 넘어간다.
  ///
  /// 사용자가 실제로 채우고 온 자리를 다시 짚어 주면 같은 말을 두 번 듣는
  /// 셈이라, 돌아오는 순간 다음으로 넘긴다.
  Future<void> _openStepScreen(ProfileTutorialStep step) async {
    await Navigator.of(context).pushNamed(step.route);
    if (!mounted) return;
    ref.read(profileTutorialProvider.notifier).next();
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(profileTutorialProvider).step;
    if (step == null) return const SizedBox.shrink();

    // 자리 계산은 이번 프레임의 배치가 끝난 뒤에만 정확하다.
    //
    // 항목이 바뀔 때만이 아니라 다시 그릴 때마다 잰다. 등록을 마치고 돌아오면
    // 카드에 적히는 내용이 달라져 높이가 바뀌는데, 한 번 잰 자리를 그대로 두면
    // 구멍이 엉뚱한 카드를 덮는다.
    final isNewStep = step != _resolvedStep;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _resolveHole(step, scroll: isNewStep);
    });

    final hole = _resolvedStep == step ? _hole : null;

    return Positioned.fill(
      child: Semantics(
        container: true,
        // 막이 화면을 가리는 동안에는 뒤쪽을 누를 수 없다. 안내를 따라가는
        // 길을 하나로 두려는 것이다.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          // 말풍선 자리는 이 막의 크기를 기준으로 잡아야 한다. 화면 전체
          // 높이로 계산하면 앱바와 하단 탭만큼 아래로 밀려 버튼이 가려진다.
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _SpotlightPainter(hole: hole)),
                ),
                _TutorialCallout(
                  step: step,
                  hole: hole,
                  viewport: constraints.biggest,
                  onOpen: () => _openStepScreen(step),
                  onNext: () =>
                      ref.read(profileTutorialProvider.notifier).next(),
                  onSkip: () =>
                      ref.read(profileTutorialProvider.notifier).skip(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 화면을 덮고 [hole]만 뚫어 두는 막.
class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({required this.hole});

  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()..addRect(Offset.zero & size);
    // 꽤 짙게 덮는다. 말풍선 아래 버튼이 판 없이 막 위에 바로 놓이는데, 막이
    // 옅으면 뒤쪽 카드 글자가 비쳐 버튼 글자와 겹쳐 읽힌다.
    final scrimPaint = Paint()..color = const Color(0xE0101828);

    if (hole == null) {
      canvas.drawPath(scrim, scrimPaint);
      return;
    }

    // 카드보다 살짝 넉넉하게 뚫어, 밝은 영역이 카드 모서리를 자르지 않게 한다.
    final opening = RRect.fromRectAndRadius(
      hole!.inflate(6),
      const Radius.circular(20),
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        scrim,
        Path()..addRRect(opening),
      ),
      scrimPaint,
    );
    canvas.drawRRect(
      opening,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) => oldDelegate.hole != hole;
}

/// 막 위에 바로 놓이는 보조 버튼의 모양.
final _quietButtonStyle = TextButton.styleFrom(
  foregroundColor: Colors.white,
  backgroundColor: Colors.white.withValues(alpha: 0.14),
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
);

/// 비서가 하는 말을 담는 말풍선. 위쪽 비서를 향한 꼬리가 붙는다.
class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({
    required this.stepLabel,
    required this.message,
    required this.benefit,
  });

  final String stepLabel;
  final String message;
  final String benefit;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              stepLabel,
              style: const TextStyle(
                color: blue,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                height: 1.4,
                color: ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              benefit,
              style: const TextStyle(fontSize: 17, height: 1.4, color: muted),
            ),
          ],
        ),
      ),
      // 꼬리는 말풍선 바깥으로 나가야 해서 Stack에서 음수 위치로 붙인다.
      // 위쪽 비서를 향해 올려 붙인다.
      Positioned(
        left: 44,
        top: -11,
        child: CustomPaint(size: const Size(22, 12), painter: _BubbleTail()),
      ),
    ],
  );
}

class _BubbleTail extends CustomPainter {
  const _BubbleTail();

  @override
  void paint(Canvas canvas, Size size) {
    final tail = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(tail, Paint()..color = paper);
  }

  @override
  bool shouldRepaint(_BubbleTail oldDelegate) => false;
}

/// 비서와 말풍선, 그리고 그 아래 버튼들.
///
/// 짚어 주는 카드의 위아래 중 자리가 더 넓은 쪽에 붙는다. 좁은 화면에서 카드가
/// 폭을 다 쓰기 때문에 "옆"에 둘 자리가 없어서다.
///
/// 설명을 판에 담지 않고 비서가 말하는 형태로 둔다. 안내문을 읽는 것과 누가
/// 말을 거는 것은 받아들이는 느낌이 다르다.
class _TutorialCallout extends StatelessWidget {
  const _TutorialCallout({
    required this.step,
    required this.hole,
    required this.viewport,
    required this.onOpen,
    required this.onNext,
    required this.onSkip,
  });

  final ProfileTutorialStep step;
  final Rect? hole;

  /// 막의 크기. 화면 전체가 아니라 이 막이 덮은 영역이다.
  final Size viewport;

  final VoidCallback onOpen;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final total = ProfileTutorialStep.values.length;
    final current = step.index + 1;
    final isLast = current == total;
    final reducedMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final callout = Padding(
      key: profileTutorialBubbleKey(step),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 비서를 말풍선 옆이 아니라 위에 세운다. 옆에 두면 그림을 키운 만큼
          // 말풍선이 좁아져 글이 더 접히는데, 시니어에게는 글줄이 짧게 여러 번
          // 끊기는 쪽이 더 읽기 나쁘다.
          Align(
            alignment: Alignment.centerLeft,
            child: AnimatedSwitcher(
              duration: reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              child: Image.asset(
                // 비서 그림은 음성 검색과 같은 자산을 쓴다. 같은 인물이 앱
                // 곳곳에서 같은 표정으로 말해야 누구인지 헷갈리지 않는다.
                step.mascotState.assetPath,
                key: ValueKey(step.mascotState.assetPath),
                width: 124,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ),
          _SpeechBubble(
            stepLabel: '$current / $total',
            message: step.message,
            benefit: step.benefit,
          ),
          const SizedBox(height: 14),
          // 권유에 바로 응할 수 있는 자리. 안내를 읽고 나서 어디로 가야 할지
          // 다시 찾게 두지 않는다.
          //
          // 버튼은 말풍선 밖에 둔다. 말풍선은 비서가 하는 말이고 버튼은 사용자가
          // 하는 일이라, 같은 자리에 담으면 누가 말하는 건지 흐려진다.
          FilledButton(
            key: profileTutorialActionKey,
            onPressed: onOpen,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 60),
              textStyle: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            child: Text(step.actionLabel),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              // 막 위에 글자만 놓으면 뒤쪽 카드와 겹쳐 읽히므로, 옅은 판을
              // 깔아 글자가 앉을 자리를 만든다.
              //
              // 문구는 짧게 잡았다. 글자를 키우면서 긴 문구를 함께 두면 두
              // 버튼이 한 줄에 들어가지 않는다.
              //
              // 마지막 단계에서는 끝내기 버튼을 하나만 둔다. "마치기"와 "안내
              // 끝내기"가 나란히 있으면 무엇이 다른지 알 수 없다.
              if (!isLast)
                TextButton(
                  key: profileTutorialSkipKey,
                  onPressed: onSkip,
                  style: _quietButtonStyle,
                  child: const Text('안내 끝내기'),
                ),
              const Spacer(),
              TextButton(
                key: profileTutorialNextKey,
                onPressed: onNext,
                style: _quietButtonStyle,
                child: Text(isLast ? '마치기' : '나중에'),
              ),
            ],
          ),
        ],
      ),
    );

    // 화면 아래에 붙인다. 짚어 주는 카드 바로 옆에 붙이려 하면, 카드가 어디에
    // 놓였느냐에 따라 말풍선이 화면 밖으로 밀려 버튼을 누를 수 없게 된다.
    // 카드는 위쪽 10% 자리로 올려 두므로 아래는 늘 비어 있다.
    //
    // 넘칠 때는 뒤에서부터 보여 준다. 잘려야 한다면 인사말이 잘리는 편이
    // 버튼이 잘리는 것보다 낫다.
    return Positioned(
      left: 0,
      right: 0,
      bottom: 12,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: math.max(160, viewport.height - 24),
        ),
        child: SingleChildScrollView(reverse: true, child: callout),
      ),
    );
  }
}
