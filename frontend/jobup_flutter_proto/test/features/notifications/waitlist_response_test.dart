@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/notifications/waitlist_response_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/waitlist_preview_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/waitlist_preview_providers.dart';
import 'package:jobup_flutter_proto/src/features/notifications/data/notification_repository.dart';
import 'package:jobup_flutter_proto/src/features/notifications/notifications_page.dart';
import 'package:jobup_flutter_proto/src/features/notifications/models/app_notification.dart';
import 'package:jobup_flutter_proto/src/features/notifications/providers/notification_providers.dart';

void main() {
  const pendingSurface = Color(0xFFFFDAD2);
  const acceptedSurface = Color(0xFFE0EADF);

  // 목록의 첫 Card가 대기 제안 카드다. 뒤따르는 Card들은 일반 알림 타일.
  Card waitlistCard(WidgetTester tester) =>
      tester.widget<Card>(find.byType(Card).first);

  Widget testApp() => ProviderScope(
    overrides: [
      notificationRepositoryProvider.overrideWithValue(
        MockNotificationRepository(),
      ),
    ],
    child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
  );

  testWidgets('신청하기를 누르면 대기 제안 카드가 초록으로 바뀐다', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(waitlistCard(tester).color, pendingSurface);
    expect(find.text('대기 신청'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();

    expect(waitlistCard(tester).color, acceptedSurface);
    expect(find.text('참여 확정'), findsOneWidget);
    expect(find.text(WaitlistResponse.accepted.message), findsOneWidget);
  });

  testWidgets('거절하면 카드 색은 그대로 둔다', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '거절하기'));
    await tester.pumpAndSettle();

    expect(waitlistCard(tester).color, pendingSurface);
    expect(find.text(WaitlistResponse.declined.message), findsOneWidget);
  });

  testWidgets('우상단 닫기 버튼으로 알림을 목록에서 제거한다', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('신청 가능해요 알림 닫기'));
    await tester.pumpAndSettle();

    expect(find.text('신청 가능해요'), findsNothing);
    expect(find.text('근무 공고가 취소되었어요'), findsOneWidget);
    expect(find.text('새 알림 1개가 있어요.'), findsOneWidget);
  });

  testWidgets('알림을 옆으로 밀어 목록에서 제거한다', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('notification-2')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('근무 공고가 취소되었어요'), findsNothing);
    expect(find.text('신청 가능해요'), findsOneWidget);
    expect(find.text('새 알림 1개가 있어요.'), findsOneWidget);
  });

  testWidgets('신청 가능 시간이 지나면 만료 문구를 표시하고 응답을 막는다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(
            _ExpiredNotificationRepository(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('신청 시간이 지났어요'), findsOneWidget);
    expect(find.text('신청 마감'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '신청하기'), findsNothing);
    expect(find.widgetWithText(OutlinedButton, '거절하기'), findsNothing);
  });

  testWidgets('자리 알림은 5분 뒤 신청 마감 문구를 표시한다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(
            _FiveMinuteNotificationRepository(),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('5분 뒤 신청 마감됩니다'), findsOneWidget);
  });

  testWidgets('알림 탭의 신청하기로 실제 승계 제안을 수락한다', (tester) async {
    final waitlistRepository = _OfferedWaitlistRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(
            MockNotificationRepository(),
          ),
          notificationsEnabledProvider.overrideWithValue(true),
          waitlistPreviewRepositoryProvider.overrideWithValue(
            waitlistRepository,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, '신청하기').first);
    await tester.pumpAndSettle();

    expect(waitlistRepository.acceptedId, 'application-10');
    expect(find.text('참여 확정'), findsOneWidget);
  });

  testWidgets('알림 탭의 거절하기로 실제 승계 제안을 거절한다', (tester) async {
    final waitlistRepository = _OfferedWaitlistRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(
            MockNotificationRepository(),
          ),
          notificationsEnabledProvider.overrideWithValue(true),
          waitlistPreviewRepositoryProvider.overrideWithValue(
            waitlistRepository,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: NotificationsPage())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '거절하기').first);
    await tester.pumpAndSettle();

    expect(waitlistRepository.rejectedId, 'application-10');
    expect(find.text(WaitlistResponse.declined.message), findsOneWidget);
  });

  test('offset 없는 승계 만료 시각은 한국 시간으로 해석한다', () {
    final notification = AppNotification.fromJson({
      'notificationId': 1,
      'type': 'SUCCESSION_OFFER',
      'title': '빈자리가 났어요',
      'body': '신청해 주세요.',
      'expiresAt': '2026-08-03T12:01:32.927553',
      'createdAt': '2026-08-03T02:56:32.970343',
      'read': false,
    });

    expect(
      notification.expiresAt?.toUtc(),
      DateTime.utc(2026, 8, 3, 3, 1, 32, 927, 553),
    );
  });
}

class _ExpiredNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationInbox> getNotifications() async => NotificationInbox(
    notifications: [
      AppNotification(
        id: 100,
        type: AppNotificationType.successionOffer,
        title: '신청 가능해요',
        body: '대기한 근무에 참여할 수 있어요.',
        createdAt: DateTime.now().subtract(const Duration(minutes: 10)),
        expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        isRead: false,
      ),
    ],
    unreadCount: 1,
  );

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(int notificationId) async {}
}

class _FiveMinuteNotificationRepository implements NotificationRepository {
  @override
  Future<NotificationInbox> getNotifications() async => NotificationInbox(
    notifications: [
      AppNotification(
        id: 101,
        type: AppNotificationType.successionOffer,
        title: '빈자리가 났어요',
        body: '대기한 근무에 참여할 수 있어요.',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(const Duration(minutes: 4, seconds: 59)),
        isRead: false,
      ),
    ],
    unreadCount: 1,
  );

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(int notificationId) async {}
}

class _OfferedWaitlistRepository implements WaitlistPreviewRepository {
  String? acceptedId;
  String? rejectedId;

  @override
  Future<List<WaitlistPreview>> getWaitlistPreviews() async => [
    WaitlistPreview(
      id: 'application-10',
      jobPostId: '10',
      jobTitle: '물류센터 분류',
      position: 4,
      recruitCount: 3,
      status: WaitlistPreviewStatus.offerAvailable,
      offerExpiresAt: DateTime.now().add(const Duration(minutes: 5)),
    ),
  ];

  @override
  Future<void> acceptOffer(String id) async {
    acceptedId = id;
  }

  @override
  Future<void> rejectOffer(String id) async {
    rejectedId = id;
  }
}
