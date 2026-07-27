import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('예정된 일정과 지난 근무를 전환한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);
    expect(find.text('앞으로 2건이 있어요'), findsOneWidget);

    await debugStep(tester, '지난 근무 보기', () async {
      await tester.tap(find.text('지난 일'));
    });

    expect(find.text('3번'), findsOneWidget);
    expect(find.text('신창동 꽃가게 포장'), findsOneWidget);
    expect(find.text('3시간 · 39,000원 지급 완료'), findsOneWidget);
    expect(find.text('송정동 반찬가게 포장 보조'), findsNothing);

    await debugStep(tester, '예정된 근무로 복귀', () async {
      await tester.tap(find.text('예정된 일'));
    });

    expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);
    expect(find.text('3번'), findsNothing);
  });
}
