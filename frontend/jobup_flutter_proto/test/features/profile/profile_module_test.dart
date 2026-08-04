@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/profile/profile_module_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/profile/widgets/profile_module.dart';

void main() {
  Future<void> pumpModule(WidgetTester tester, List<String> details) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileModule(
            icon: Icons.badge_outlined,
            title: '자격증·면허',
            details: details,
          ),
        ),
      ),
    );
  }

  testWidgets('항목이 두 개까지면 전부 보여 주고 카드를 누를 수 없다', (tester) async {
    await pumpModule(tester, const ['조리사', '지게차운전기능사']);

    expect(find.text('조리사'), findsOneWidget);
    expect(find.text('지게차운전기능사'), findsOneWidget);
    expect(find.textContaining('모두 보기'), findsNothing);

    await tester.tap(find.byType(ProfileModule));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, '닫기'), findsNothing);
  });

  testWidgets('항목이 세 개 이상이면 두 개만 보여 주고 마지막 줄에 생략 표시를 붙인다', (tester) async {
    await pumpModule(tester, const ['조리사', '지게차운전기능사', '요양보호사', '전기기능사']);

    expect(find.text('조리사'), findsOneWidget);
    expect(find.text('지게차운전기능사 …'), findsOneWidget);
    expect(find.text('요양보호사'), findsNothing);
    expect(find.text('전기기능사'), findsNothing);
    expect(find.text('모두 보기'), findsOneWidget);
  });

  testWidgets('카드를 누르면 바텀시트에서 모든 항목을 확인하고 닫을 수 있다', (tester) async {
    await pumpModule(tester, const ['조리사', '지게차운전기능사', '요양보호사', '전기기능사']);

    await tester.tap(find.byType(ProfileModule));
    await tester.pumpAndSettle();

    expect(find.text('모두 4개'), findsOneWidget);
    expect(find.text('요양보호사'), findsOneWidget);
    expect(find.text('전기기능사'), findsOneWidget);
    // 시트에서는 생략 표시 없이 원래 문구로 보여 준다.
    // (카드는 시트 뒤에 그대로 남아 있어 '… ' 문구도 함께 트리에 있다.)
    expect(find.text('지게차운전기능사'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '닫기'));
    await tester.pumpAndSettle();
    expect(find.text('모두 4개'), findsNothing);
  });

  testWidgets('항목이 하나면 글머리 기호 없이 그대로 보여 준다', (tester) async {
    await pumpModule(tester, const ['등록된 자격증이 없어요']);

    expect(find.text('등록된 자격증이 없어요'), findsOneWidget);
    expect(find.text('·'), findsNothing);
  });
}
