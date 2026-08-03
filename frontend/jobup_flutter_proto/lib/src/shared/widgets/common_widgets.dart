import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle({super.key, required this.kicker, required this.title});

  final String kicker;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        kicker,
        style: const TextStyle(color: blue, fontWeight: FontWeight.w800),
      ),
      Text(title, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: blue,
        fontSize: 12,
        fontWeight: FontWeight.w900,
      ),
    ),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: const TextStyle(color: muted, fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class SimpleSchedule extends StatelessWidget {
  const SimpleSchedule({
    super.key,
    required this.day,
    required this.label,
    required this.title,
    required this.info,
  });

  final String day;
  final String label;
  final String title;
  final String info;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: blueSoft,
        child: Text(
          day,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: blue,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text('$label\n$info'),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    super.key,
    required this.icon,
    required this.type,
    required this.title,
    required this.text,
    this.onDismiss,
  });

  final IconData icon;
  final String type;
  final String title;
  final String text;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: blueSoft,
        child: Icon(icon, color: blue),
      ),
      trailing: onDismiss == null
          ? null
          : IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close),
              tooltip: '$title 알림 닫기',
            ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type,
            style: const TextStyle(
              color: blue,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
      subtitle: Text(text),
    ),
  );
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(label, style: const TextStyle(fontSize: 12, color: muted)),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
      ),
    ],
  );
}

void showAppSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
