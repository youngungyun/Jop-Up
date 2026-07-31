import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('프로필 수정 화면에서 가능한 시간을 수정하고 저장한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 정보');

    await debugStep(tester, '프로필 수정 화면 열기', () async {
      await tester.tap(find.byTooltip('프로필 수정'));
    });

    expect(find.text('프로필 수정'), findsOneWidget);
    expect(find.text('이름'), findsOneWidget);
    expect(find.text('연락처'), findsOneWidget);

    await scrollTo(tester, find.text('가능한 시간과 선호하는 일'));
    await debugStep(tester, '가능한 시간 편집 화면 열기', () async {
      await tester.tap(find.text('가능한 시간과 선호하는 일'));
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

    expect(find.text('프로필 수정'), findsOneWidget);
    expect(find.text('가능한 시간을 저장했어요.'), findsOneWidget);
  });
}
