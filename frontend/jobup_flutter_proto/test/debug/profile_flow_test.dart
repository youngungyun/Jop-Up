import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('프로필에서 가능한 시간을 수정하고 저장한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 정보');

    await scrollTo(tester, find.text('가능한 시간'));
    await debugStep(tester, '내 소개 카드 열기', () async {
      await tester.tap(find.text('가능한 시간'));
    });

    expect(find.text('내 소개 카드'), findsOneWidget);
    expect(find.text('일할 수 있는 시간'), findsOneWidget);

    await debugStep(tester, '가능한 시간 편집 화면 열기', () async {
      await tester.tap(find.text('일할 수 있는 시간'));
    });

    expect(find.text('언제 일할 수 있으세요?'), findsOneWidget);
    final before = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, '평일 오후'),
    );
    expect(before.selected, isFalse);

    await debugStep(tester, '평일 오후 선택', () async {
      await tester.tap(find.widgetWithText(FilterChip, '평일 오후'));
    });
    final after = tester.widget<FilterChip>(
      find.widgetWithText(FilterChip, '평일 오후'),
    );
    expect(after.selected, isTrue);

    await debugStep(tester, '가능한 시간 저장', () async {
      await tester.tap(find.widgetWithText(FilledButton, '저장하기'));
    });

    expect(find.text('내 소개 카드'), findsOneWidget);
    expect(find.text('가능한 시간을 저장했어요.'), findsOneWidget);
  });
}
