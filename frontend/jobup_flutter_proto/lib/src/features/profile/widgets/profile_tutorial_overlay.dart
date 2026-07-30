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
    final scrimPaint = Paint()..color = const Color(0xC7101828);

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

/// 비서 그림과 설명, 그리고 다음·건너뛰기 버튼.
///
/// 짚어 주는 카드의 위아래 중 자리가 더 넓은 쪽에 붙는다. 좁은 화면에서 카드가
/// 폭을 다 쓰기 때문에 "옆"에 둘 자리가 없어서다. 비서 그림은 설명 문구 옆에
/// 나란히 세워 누가 말하는지 드러낸다.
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

    final callout = Container(
      key: profileTutorialBubbleKey(step),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$current / $total',
            style: const TextStyle(
              color: blue,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 비서 그림은 음성 검색과 같은 자산을 쓴다. 같은 인물이 앱 곳곳에서
              // 같은 표정으로 말해야 사용자가 누구인지 헷갈리지 않는다.
              AnimatedSwitcher(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                child: Image.asset(
                  step.mascotState.assetPath,
                  key: ValueKey(step.mascotState.assetPath),
                  width: 64,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.message,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      step.benefit,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 권유에 바로 응할 수 있는 자리. 안내를 읽고 나서 어디로 가야 할지
          // 다시 찾게 두지 않는다.
          FilledButton(
            key: profileTutorialActionKey,
            onPressed: onOpen,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            child: Text(step.actionLabel),
          ),
          // 버튼을 더 쌓으면 말풍선이 길어져 짚어 주는 카드를 밀어낸다.
          // 넘어가기와 그만두기는 한 줄에 나란히 둔다.
          Row(
            children: [
              TextButton(
                key: profileTutorialSkipKey,
                onPressed: onSkip,
                child: const Text('안내 그만보기'),
              ),
              const Spacer(),
              TextButton(
                key: profileTutorialNextKey,
                onPressed: onNext,
                child: Text(isLast ? '마치기' : '나중에 할게요'),
              ),
            ],
          ),
        ],
      ),
    );

    // 자리를 아직 재지 못했으면 가운데에 띄운다. 설명이 사라져 보이는 것보다
    // 낫고, 다음 프레임에 제자리를 찾는다.
    if (hole == null) return Center(child: callout);

    // 위아래 중 넓은 쪽에 붙인다. 남는 자리가 말풍선보다 좁으면 그 안에서
    // 스크롤되게 두어, 어떤 경우에도 버튼이 화면 밖으로 나가지 않게 한다.
    final spaceBelow = viewport.height - hole!.bottom;
    final showBelow = spaceBelow >= hole!.top;

    return Positioned.fill(
      child: Padding(
        padding: EdgeInsets.only(
          top: showBelow ? hole!.bottom + 16 : 0,
          bottom: showBelow ? 0 : math.max(0, viewport.height - hole!.top + 16),
        ),
        child: Align(
          alignment: showBelow ? Alignment.topCenter : Alignment.bottomCenter,
          child: SingleChildScrollView(child: callout),
        ),
      ),
    );
  }
}
