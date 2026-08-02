import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_frame.dart';
import 'package:jobup_flutter_proto/src/features/notifications/models/app_notification.dart';
import 'package:jobup_flutter_proto/src/features/notifications/providers/notification_providers.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  testWidgets('내 일정 화면에서 새 알림을 받으면 인앱 배너를 표시한다', (tester) async {
    await pumpDebugApp(tester);

    final context = tester.element(find.byType(AppFrame));
    final container = ProviderScope.containerOf(context);
    container.read(notificationArrivalHandlerProvider)(
      AppNotification(
        id: 999,
        type: AppNotificationType.successionOffer,
        title: '빈자리가 났어요',
        body: '대기한 근무에 지금 참여할 수 있어요.',
        jobPostId: 10,
        createdAt: DateTime(2026, 8, 2),
        isRead: false,
      ),
    );
    await tester.pump();

    expect(find.text('새 알림'), findsOneWidget);
    expect(find.text('빈자리가 났어요'), findsOneWidget);
    expect(find.text('알림 보기'), findsOneWidget);

    await tester.tap(find.text('알림 보기'));
    await tester.pump();

    expect(find.text('새 알림'), findsNothing);
    expect(find.text('알림'), findsWidgets);
  });
}
