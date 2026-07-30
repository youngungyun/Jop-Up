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
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback action;
  final bool incomplete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: ClipRRect(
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
