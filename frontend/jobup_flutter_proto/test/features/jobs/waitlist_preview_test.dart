import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';
import 'package:jobup_flutter_proto/src/features/schedule/schedule_page.dart';
import 'package:jobup_flutter_proto/src/shared/format.dart';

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

    // 대기중인 신청은 달력 위 한 줄 띠로 요약되고, 상세는 눌러서 연다.
    await debugStep(tester, '대기중 상세 열기', () async {
      await tester.tap(find.byKey(waitlistBannerKey));
    });

    // 대기번호는 달력의 날짜 숫자와 겹칠 수 있어 카드 안으로 범위를 좁힌다.
    Finder inWaitlistCard(String text) => find.descendant(
      of: find
          .ancestor(of: find.text('현재 대기번호'), matching: find.byType(Card))
          .first,
      matching: find.text(text),
    );

    expect(find.text('현재 대기번호'), findsOneWidget);
    expect(inWaitlistCard('3'), findsOneWidget);

    // 언제 일하는 자리인지 모르면 수락 여부를 판단할 수 없다.
    // 돈과 시간은 각자의 줄에 있어야 시급인지 총액인지 헷갈리지 않는다.
    final workDay = DateTime.now().add(const Duration(days: 4));
    expect(find.text('날짜'), findsOneWidget);
    expect(find.text(dateLabel(workDay)), findsOneWidget);
    expect(find.text('오전 9:00~오후 1:00'), findsOneWidget);
    expect(find.text('총 시간'), findsOneWidget);
    expect(find.text('4시간'), findsOneWidget);
    expect(find.text('받는 돈'), findsOneWidget);
    expect(find.text('48,000원'), findsOneWidget);

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('대기 상태 새로고침'));
      await tester.pumpAndSettle();
    }

    expect(inWaitlistCard('1'), findsOneWidget);

    await debugStep(tester, '자리 발생까지 새로고침', () async {
      await tester.tap(find.byTooltip('대기 상태 새로고침'));
    });

    expect(find.text('자리 났어요'), findsOneWidget);
    expect(find.text('지금 수락하면 근무가 확정돼요.'), findsOneWidget);

    await tapVisible(tester, find.text('근무 수락'));
    expect(find.text('근무를 수락할까요?'), findsOneWidget);

    await debugStep(tester, '수락 확정', () async {
      await tester.tap(find.text('수락하기'));
    });

    expect(find.text('근무를 수락했어요.'), findsOneWidget);
    // 수락하면 시트가 닫히고 띠도 사라진다.
    expect(find.text('현재 대기번호'), findsNothing);
    expect(find.byKey(waitlistBannerKey), findsNothing);
  });

  testWidgets('자리가 나면 띠 문구가 수락 안내로 바뀐다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    expect(find.textContaining('대기 3번'), findsOneWidget);

    // 상세를 열지 않고 띠만 봐도 자리가 났는지 알 수 있어야 한다.
    await debugStep(tester, '자리 날 때까지 새로고침', () async {
      await tester.tap(find.byKey(waitlistBannerKey));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('대기 상태 새로고침'));
        await tester.pumpAndSettle();
      }
      await tester.tapAt(const Offset(10, 10)); // 시트 밖을 눌러 닫는다
    });

    expect(find.text('자리 났어요 · 수락하기'), findsOneWidget);
  });
}
