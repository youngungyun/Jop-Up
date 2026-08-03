import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

const _stripLength = 18;
const _settleDuration = Duration(milliseconds: 380);

/// 배지 둘레에 반짝이는 위치(중심 기준 대략적인 방향). 값 자체에 특별한
/// 의미는 없고, -1..1 범위를 벗어나 원 바깥쪽에 나오도록 잡은 좌표다.
const _sparkleAlignments = [
  Alignment(-1.3, -1.2),
  Alignment(1.3, -1.1),
  Alignment(-1.2, 1.2),
  Alignment(1.3, 1.3),
];

/// 숫자 하나를 슬롯머신 릴처럼 돌려서 보여주는 원형 배지.
///
/// [target]보다 큰 수부터 1씩 줄어드는 연속된 숫자 띠를 만들어 그 길이만큼
/// 스크롤한 뒤 정확히 [target]에서 멈춘다. 무작위 숫자가 아니라 순서대로
/// 줄어드는 숫자를 써서 "세는" 것처럼 보이게 한다. 멈추는 순간 살짝
/// 튕기면서 둘레에 반짝임이 잠깐 나타나는 빵빠레 연출이 붙는다.
///
/// [target]이 바뀌면 자동으로 새 목표를 향해 다시 돈다. 위젯 바깥에서
/// 강제로 다시 돌리고 싶으면(예: 값이 그대로인 새로고침) [GlobalKey]로
/// [SlotNumberBadgeState.spin]을 직접 호출하면 된다. [onSpinStart]/
/// [onSettled]로 감싸는 화면이 "숫자만 보이다가 확정되면 텍스트가
/// 나타나는" 연출을 이 배지와 맞춰 재생할 수 있다.
class SlotNumberBadge extends StatefulWidget {
  const SlotNumberBadge({
    super.key,
    required this.target,
    this.size = 60,
    this.itemExtent = 34,
    this.fontSize = 24,
    this.spinDuration = const Duration(milliseconds: 900),
    this.onSpinStart,
    this.onSettled,
  });

  final int target;
  final double size;
  final double itemExtent;
  final double fontSize;
  final Duration spinDuration;

  /// 릴이 다시 돌기 시작할 때(처음 표시되거나 새로고침될 때) 호출된다.
  final VoidCallback? onSpinStart;

  /// 릴이 실제 순번에 멈춘 순간 호출된다.
  final VoidCallback? onSettled;

  @override
  State<SlotNumberBadge> createState() => SlotNumberBadgeState();
}

class SlotNumberBadgeState extends State<SlotNumberBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _offset;
  late List<int> _reelNumbers;
  bool _settled = false;
  Timer? _settleTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.spinDuration,
    );
    _reelNumbers = [widget.target];
    _offset = const AlwaysStoppedAnimation(0);
    spin();
  }

  @override
  void didUpdateWidget(covariant SlotNumberBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.target != widget.target) {
      spin();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _settleTimer?.cancel();
    super.dispose();
  }

  /// 실제 목표보다 큰 수부터 하나씩 줄어들며 마지막 칸에서 정확히 목표가
  /// 되는 띠를 만들고, 처음부터 다시 재생한다.
  void spin() {
    _settleTimer?.cancel();
    // initState/didUpdateWidget 중에 호출되면 이 시점엔 부모가 아직 빌드
    // 중이라 부모의 setState를 바로 부르면 안 된다. 다음 프레임으로 미룬다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onSpinStart?.call();
    });
    final target = widget.target;
    final start = target + _stripLength - 1;
    setState(() {
      _settled = false;
      _reelNumbers = [for (var i = 0; i < _stripLength; i++) start - i];
      _offset =
          Tween<double>(
            begin: 0,
            end: (_reelNumbers.length - 1) * widget.itemExtent,
          ).animate(
            CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
          );
    });
    _controller
      ..stop()
      ..reset()
      ..forward().whenComplete(() {
        if (!mounted) return;
        setState(() => _settled = true);
        widget.onSettled?.call();
        _settleTimer = Timer(_settleDuration, () {
          if (mounted) setState(() => _settled = false);
        });
      });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size + 28,
      height: widget.size + 28,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          _buildBadge(),
          for (final alignment in _sparkleAlignments)
            Align(
              alignment: alignment,
              child: _Sparkle(visible: _settled, color: blue),
            ),
        ],
      ),
    );
  }

  Widget _buildBadge() {
    return AnimatedScale(
      scale: _settled ? 1.14 : 1.0,
      duration: _settleDuration,
      curve: Curves.easeOut,
      child: Container(
        width: widget.size,
        height: widget.size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: blue, shape: BoxShape.circle),
        child: ClipRect(
          child: SizedBox(
            height: widget.itemExtent,
            width: widget.size * 2 / 3,
            // 릴 전체(숫자 18개)는 한 칸보다 훨씬 길기 때문에, 위 SizedBox의
            // 높이 제약이 안쪽 Column까지 그대로 내려가면 오버플로가 난다.
            // OverflowBox로 안쪽 레이아웃만 높이 제약을 풀어주고, 실제
            // 화면에 보이는 건 바깥 ClipRect가 한 칸만큼만 잘라서 보여준다.
            child: OverflowBox(
              minHeight: 0,
              maxHeight: double.infinity,
              alignment: Alignment.topCenter,
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -_offset.value),
                  child: child,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final number in _reelNumbers)
                      SizedBox(
                        height: widget.itemExtent,
                        child: Center(
                          // 숫자 글꼴은 아래쪽 여백이 조금 더 커서 수학적인
                          // 중앙에 놓으면 시각적으로 살짝 내려가 보인다.
                          child: Transform.translate(
                            offset: Offset(0, -widget.itemExtent * 0.035),
                            child: Text(
                              '$number',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: widget.fontSize,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 확정 순간에만 잠깐 반짝 나타났다 사라지는 별 아이콘 하나.
class _Sparkle extends StatelessWidget {
  const _Sparkle({required this.visible, required this.color});

  final bool visible;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: _settleDuration,
      curve: Curves.easeOut,
      child: AnimatedScale(
        scale: visible ? 1 : 0.2,
        duration: _settleDuration,
        curve: Curves.elasticOut,
        child: Icon(Icons.auto_awesome, size: 16, color: color),
      ),
    );
  }
}
