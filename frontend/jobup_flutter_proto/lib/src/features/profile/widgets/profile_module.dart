import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ProfileModule extends StatelessWidget {
  const ProfileModule({
    super.key,
    required this.icon,
    required this.title,
    required this.details,
    this.incomplete = false,
    this.spotlightKey,
    this.onTap,
  });

  /// 카드에 한 번에 보여 줄 세부 항목 수.
  ///
  /// 자격증이나 관심 지역을 여러 개 등록하면 카드가 계속 길어져 프로필 화면
  /// 전체를 훑기 어려워진다. 앞의 두 개만 보여 주고 나머지는 팝업으로 넘긴다.
  static const _maxVisibleDetails = 2;

  final IconData icon;
  final String title;

  /// 세부 항목을 한 줄에 이어 붙이지 않고 항목마다 한 줄씩 표시한다.
  ///
  /// 항목이 하나면 글머리 기호 없이 그대로 보여 주고, 둘 이상이면 항목별로
  /// 끊어 보여 준다. [_maxVisibleDetails]를 넘으면 마지막 줄에 `…`을 붙이고
  /// 카드를 눌러 전체를 확인할 수 있게 한다.
  final List<String> details;

  final bool incomplete;

  /// 프로필 등록 안내가 이 카드에 스포트라이트를 씌울 때 쓰는 키.
  ///
  /// 위젯 바깥이 아니라 카드 자체에 붙인다. 아래쪽 여백까지 포함해서 재면
  /// 밝은 영역이 카드보다 아래로 처져 보인다.
  final GlobalKey? spotlightKey;

  /// 카드를 눌렀을 때 곧장 고치러 보내는 항목에만 넘긴다(한 줄 소개).
  ///
  /// 넘기면 "모두 보기" 팝업 대신 이 동작이 우선한다.
  final VoidCallback? onTap;

  bool get _hasHiddenDetails => details.length > _maxVisibleDetails;

  List<String> get _visibleDetails {
    if (!_hasHiddenDetails) return details;

    final visible = details.take(_maxVisibleDetails).toList();
    visible[visible.length - 1] = '${visible.last} …';
    return visible;
  }

  /// 전체 항목을 바텀시트로 보여 준다.
  ///
  /// 앱의 다른 화면(정산 상세·신청 흐름·설문)도 내용을 보여 줄 때 바텀시트를
  /// 쓴다. `AlertDialog`는 확인·취소를 묻는 자리에만 쓰므로 여기서는 쓰지 않는다.
  Future<void> _showAllDetails(BuildContext context) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: blueSoft,
                      child: Icon(icon, color: blue, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(
                              sheetContext,
                            ).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '모두 ${details.length}개',
                            style: const TextStyle(
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // 항목이 많아 화면을 넘겨도 닫기 버튼은 늘 보이게 둔다.
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final line in details)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _DetailTile(text: line),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('닫기'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Material(
      key: spotlightKey,
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        // 카드는 기본적으로 상세 조회 전용이고, 고치기는 상단 편집 버튼으로
        // 들어간다. [onTap]을 받은 항목만 눌러서 바로 고칠 수 있다.
        // 숨긴 항목이 없으면 팝업에 더 보여 줄 내용도 없으므로 누를 수 없게 둔다.
        onTap:
            onTap ??
            (_hasHiddenDetails ? () => _showAllDetails(context) : null),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: incomplete
                    ? const Color(0xFFFFDAD2)
                    : blueSoft,
                child: Icon(
                  icon,
                  color: incomplete ? const Color(0xFFA53B2A) : blue,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    _Details(details: _visibleDetails),
                    if (_hasHiddenDetails) ...[
                      const SizedBox(height: 6),
                      const Text(
                        '모두 보기',
                        style: TextStyle(
                          color: blue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                incomplete ? Icons.info_outline : Icons.check_circle,
                color: incomplete ? const Color(0xFFA53B2A) : blue,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({required this.details});

  final List<String> details;

  @override
  Widget build(BuildContext context) {
    if (details.length <= 1) {
      return Text(
        details.isEmpty ? '' : details.first,
        style: _detailTextStyle(context),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, line) in details.indexed)
          Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 4),
            child: _DetailLine(text: line),
          ),
      ],
    );
  }
}

/// "모두 보기" 팝업에서 항목 하나를 담는 칸.
///
/// 카드 안에서는 공간이 좁아 점(·)으로만 끊지만, 팝업은 항목을 훑어보는
/// 자리이므로 칸마다 배경을 깔아 경계를 뚜렷하게 만든다. 글자가 커지는
/// 기기에서도 칸이 서로 붙어 보이지 않는다.
class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: paper,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.check_circle, size: 20, color: blue),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: DefaultTextStyle.of(context).style.copyWith(
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
      ],
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = _detailTextStyle(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('·', style: style),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// 시스템 글자 크기를 키운 기기에서도 줄 간격이 붙어 보이지 않게 넉넉히 둔다.
TextStyle _detailTextStyle(BuildContext context) =>
    DefaultTextStyle.of(context).style.copyWith(height: 1.35);
