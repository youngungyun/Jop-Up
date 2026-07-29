import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/notifications/notifications_page.dart';

void main() {
  const pendingSurface = Color(0xFFFFDAD2);
  const acceptedSurface = Color(0xFFE0EADF);

  // 목록의 첫 Card가 대기 제안 카드다. 뒤따르는 Card들은 일반 알림 타일.
  Card waitlistCard(WidgetTester tester) =>
      tester.widget<Card>(find.byType(Card).first);

  testWidgets('할게요를 누르면 대기 제안 카드가 초록으로 바뀐다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NotificationsPage())),
    );

    expect(waitlistCard(tester).color, pendingSurface);
    expect(find.text('대기 신청'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '할게요'));
    await tester.pumpAndSettle();

    expect(waitlistCard(tester).color, acceptedSurface);
    expect(find.text('참여 확정'), findsOneWidget);
    expect(find.text(WaitlistResponse.accepted.message), findsOneWidget);
  });

  testWidgets('거절하면 카드 색은 그대로 둔다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: NotificationsPage())),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, '이번엔 안 할게요'));
    await tester.pumpAndSettle();

    expect(waitlistCard(tester).color, pendingSurface);
    expect(find.text(WaitlistResponse.declined.message), findsOneWidget);
  });
}
