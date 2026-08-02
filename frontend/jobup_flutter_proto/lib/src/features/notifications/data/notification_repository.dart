import '../../../core/network/api_client.dart';
import '../models/app_notification.dart';

abstract interface class NotificationRepository {
  Future<NotificationInbox> getNotifications();

  Future<void> markRead(int notificationId);

  Future<void> markAllRead();
}

class HttpNotificationRepository implements NotificationRepository {
  const HttpNotificationRepository(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<NotificationInbox> getNotifications() async {
    final response = await _apiClient.get(
      '/api/notifications',
      query: {'limit': 100},
    );
    return NotificationInbox.fromJson(response.data as Map<String, Object?>);
  }

  @override
  Future<void> markRead(int notificationId) async {
    await _apiClient.patch('/api/notifications/$notificationId/read');
  }

  @override
  Future<void> markAllRead() async {
    await _apiClient.patch('/api/notifications/read-all');
  }
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository()
    : _notifications = [
        AppNotification(
          id: 1,
          type: AppNotificationType.successionOffer,
          title: '빈자리가 났어요',
          body: '대기하신 하남동 물류센터 소포 분류에 지금 참여할 수 있어요.',
          jobPostId: 10,
          expiresAt: DateTime.now().add(const Duration(minutes: 12)),
          createdAt: DateTime.now(),
          isRead: false,
        ),
        AppNotification(
          id: 2,
          type: AppNotificationType.jobPostCanceled,
          title: '근무 공고가 취소되었어요',
          body: '신창동 꽃가게 포장 공고가 취소되었습니다.',
          jobPostId: 11,
          createdAt: DateTime.now().subtract(const Duration(minutes: 20)),
          isRead: false,
        ),
      ];

  final List<AppNotification> _notifications;

  @override
  Future<NotificationInbox> getNotifications() async => NotificationInbox(
    notifications: List.unmodifiable(_notifications),
    unreadCount: _notifications.where((item) => !item.isRead).length,
  );

  @override
  Future<void> markRead(int notificationId) async {
    final index = _notifications.indexWhere(
      (item) => item.id == notificationId,
    );
    if (index >= 0) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }

  @override
  Future<void> markAllRead() async {
    for (var index = 0; index < _notifications.length; index++) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
    }
  }
}
