import '../../../shared/server_time.dart';

enum AppNotificationType {
  successionOffer,
  jobPostCanceled,
  unfilledWarning,
  surveyRequest,
  unknown;

  static AppNotificationType fromWire(String value) {
    return switch (value) {
      'SUCCESSION_OFFER' => successionOffer,
      'JOB_POST_CANCELED' => jobPostCanceled,
      'UNFILLED_WARNING' => unfilledWarning,
      'SURVEY_REQUEST' => surveyRequest,
      _ => unknown,
    };
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.isRead,
    this.jobPostId,
    this.expiresAt,
  });

  factory AppNotification.fromJson(Map<String, Object?> json) {
    return AppNotification(
      id: (json['notificationId'] as num).toInt(),
      type: AppNotificationType.fromWire(json['type'] as String? ?? ''),
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      jobPostId: (json['jobPostId'] as num?)?.toInt(),
      expiresAt: parseKoreaLocalDateTime(json['expiresAt']),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      isRead: json['read'] as bool? ?? false,
    );
  }

  final int id;
  final AppNotificationType type;
  final String title;
  final String body;
  final int? jobPostId;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final bool isRead;

  bool get isExpired =>
      expiresAt != null && !expiresAt!.isAfter(DateTime.now());

  String? get relatedJobTitle {
    final opening = body.indexOf('‘');
    final closing = body.indexOf('’', opening + 1);
    if (opening >= 0 && closing > opening + 1) {
      return body.substring(opening + 1, closing);
    }
    return null;
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      jobPostId: jobPostId,
      expiresAt: expiresAt,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}

class NotificationInbox {
  const NotificationInbox({
    required this.notifications,
    required this.unreadCount,
  });

  factory NotificationInbox.fromJson(Map<String, Object?> json) {
    final rows = json['notifications'] as List<Object?>? ?? const [];
    return NotificationInbox(
      notifications: rows
          .whereType<Map<String, Object?>>()
          .map(AppNotification.fromJson)
          .toList(),
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
    );
  }

  final List<AppNotification> notifications;
  final int unreadCount;
}
