import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';

void main() {
  testWidgets('잡업 홈 화면이 표시된다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    expect(find.text('잡업'), findsOneWidget);
    expect(find.text('김영희님, 오늘도\n좋은 일 찾아볼까요?'), findsOneWidget);
    expect(find.text('홈'), findsOneWidget);
  });

  testWidgets('하단 내비게이션으로 일정 탭을 열 수 있다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('내 일정'));
    await tester.pumpAndSettle();

    expect(find.text('확정된 일과 지난 근무를 한눈에 확인하세요.'), findsOneWidget);
    expect(find.text('예정된 일'), findsOneWidget);
  });

  testWidgets('홈 필터를 선택하면 해당 일자리만 표시된다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();

    final todayFilter = find.widgetWithText(ChoiceChip, '오늘');

    await tester.tap(todayFilter);
    await tester.pumpAndSettle();

    expect(find.text('하남동 물류센터 소포 분류'), findsOneWidget);
    expect(find.text('수완동 마트 진열 보조'), findsNothing);
  });
}
