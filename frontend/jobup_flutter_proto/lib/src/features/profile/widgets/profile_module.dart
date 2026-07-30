import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class ProfileModule extends StatelessWidget {
  const ProfileModule({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.action,
    this.incomplete = false,
    this.spotlightKey,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback action;
  final bool incomplete;

  /// 프로필 등록 안내가 이 카드에 스포트라이트를 씌울 때 쓰는 키.
  ///
  /// 위젯 바깥이 아니라 카드 자체에 붙인다. 아래쪽 여백까지 포함해서 재면
  /// 밝은 영역이 카드보다 아래로 처져 보인다.
  final GlobalKey? spotlightKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: ClipRRect(
      key: spotlightKey,
      borderRadius: BorderRadius.circular(16),
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: action,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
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
                      const SizedBox(height: 3),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  incomplete ? Icons.add_circle_outline : Icons.check_circle,
                  color: incomplete ? const Color(0xFFA53B2A) : blue,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
