import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  group('알림 상태 변경', () {
    testWidgets('모든 알림을 읽음으로 변경한다', (tester) async {
      await pumpDebugApp(tester);
      await openBottomTab(tester, '알림');

      await debugStep(tester, '모든 알림 읽음 처리', () async {
        await tester.tap(find.widgetWithText(TextButton, '모두 읽음'));
      });

      expect(find.text('새 알림이 없어요.'), findsOneWidget);
      expect(find.text('모든 알림을 읽음으로 표시했어요.'), findsOneWidget);
    });

    testWidgets('대기 일자리 참여를 수락한다', (tester) async {
      await pumpDebugApp(tester);
      await openBottomTab(tester, '알림');

      await debugStep(tester, '대기 일자리 수락', () async {
        await tester.tap(find.widgetWithText(FilledButton, '할게요'));
      });

      expect(find.text('참여한다고 답했어요 · 근무 확정'), findsOneWidget);
      expect(find.text('할게요'), findsNothing);
      expect(find.text('이번엔 안 할게요'), findsNothing);
    });

    testWidgets('대기 일자리 참여를 거절한다', (tester) async {
      await pumpDebugApp(tester);
      await openBottomTab(tester, '알림');

      await debugStep(tester, '대기 일자리 거절', () async {
        await tester.tap(find.widgetWithText(OutlinedButton, '이번엔 안 할게요'));
      });

      expect(find.text('이번 제안은 정중히 거절했어요'), findsOneWidget);
      expect(find.text('할게요'), findsNothing);
      expect(find.text('이번엔 안 할게요'), findsNothing);
    });
  });
}
