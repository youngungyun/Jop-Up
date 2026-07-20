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
    child: ListTile(
      tileColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      onTap: action,
      leading: CircleAvatar(
        backgroundColor: incomplete ? const Color(0xFFFFDAD2) : blueSoft,
        child: Icon(icon, color: incomplete ? const Color(0xFFA53B2A) : blue),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(detail),
      trailing: Icon(
        incomplete ? Icons.add_circle_outline : Icons.check_circle,
        color: incomplete ? const Color(0xFFA53B2A) : blue,
      ),
    ),
  );
}
