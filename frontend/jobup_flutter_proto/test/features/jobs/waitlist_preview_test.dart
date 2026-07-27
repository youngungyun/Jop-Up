import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  test('전체 지원 순번에서 현재 대기번호와 앞사람 수를 계산한다', () {
    const preview = WaitlistPreview(
      jobTitle: '테스트 공고',
      position: 7,
      recruitCount: 3,
    );

    expect(preview.waitlistNumber, 4);
    expect(preview.aheadCount, 3);
    expect(preview.canAccept, isFalse);
  });

  testWidgets('현재 대기번호를 표시하고 자리가 나면 수락 UI로 전환한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    await tester.tap(find.text('대기중인 일'));
    await tester.pumpAndSettle();

    expect(find.text('현재 대기번호'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('내 앞에 2명이 기다리고 있어요.'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('대기 상태 새로고침'));
      await tester.pumpAndSettle();
    }

    expect(find.text('1'), findsOneWidget);
    expect(find.text('다음 자리가 나면 바로 알려드려요.'), findsOneWidget);

    await tester.tap(find.byTooltip('대기 상태 새로고침'));
    await tester.pumpAndSettle();

    expect(find.text('자리 났어요'), findsOneWidget);
    expect(find.text('지금 수락하면 근무가 확정돼요.'), findsOneWidget);

    await tester.tap(find.text('근무 수락'));
    await tester.pumpAndSettle();
    expect(find.text('근무를 수락할까요?'), findsOneWidget);

    await tester.tap(find.text('수락하기'));
    await tester.pumpAndSettle();

    expect(find.text('근무를 수락했어요.'), findsOneWidget);
    expect(find.text('대기 중인 신청이 없어요.'), findsOneWidget);
  });
}
