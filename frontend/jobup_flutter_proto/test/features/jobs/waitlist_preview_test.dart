@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/jobs/waitlist_preview_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';
import 'package:jobup_flutter_proto/src/features/schedule/schedule_page.dart';
import 'package:jobup_flutter_proto/src/shared/format.dart';

import '../../debug/debug_test_harness.dart';

/// 대기번호는 달력의 날짜 숫자와 겹칠 수 있어 카드 안으로 범위를 좁힌다.
Finder _inWaitlistCard(String text) => find.descendant(
  of: find
      .ancestor(of: find.text('현재 대기번호'), matching: find.byType(Card))
      .first,
  matching: find.text(text),
);

Future<void> _openWaitlistSheet(WidgetTester tester) async {
  await pumpDebugApp(tester);
  await openBottomTab(tester, '내 일정');
  await debugStep(tester, '대기중 상세 열기', () async {
    await tester.tap(find.byKey(waitlistBannerKey));
  });
}

void main() {
  test('전체 지원 순번에서 현재 대기번호와 앞사람 수를 계산한다', () {
    const preview = WaitlistPreview(
      id: 'test-1',
      jobTitle: '테스트 공고',
      position: 7,
      recruitCount: 3,
    );

    expect(preview.waitlistNumber, 4);
    expect(preview.aheadCount, 3);
    expect(preview.canAccept, isFalse);
  });

  testWidgets('대기중 상세에 근무 정보와 대기번호를 보여준다', (tester) async {
    await _openWaitlistSheet(tester);

    // 띠가 가리키던 신청(근무일이 가장 빠른 건)이 첫 장으로 열려야 한다.
    expect(find.text('수완동 마트 진열 보조'), findsOneWidget);
    expect(find.text('현재 대기번호'), findsOneWidget);
    expect(_inWaitlistCard('3'), findsOneWidget);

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

    await debugStep(tester, '대기 순번 두 칸 당기기', () async {
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byTooltip('대기 상태 새로고침'));
        await tester.pumpAndSettle();
      }
    });

    expect(_inWaitlistCard('1'), findsOneWidget);
  });

  testWidgets('좌우로 밀어 다른 대기 신청을 본다', (tester) async {
    await _openWaitlistSheet(tester);

    expect(find.text('수완동 마트 진열 보조'), findsOneWidget);
    expect(find.text('하남동 물류센터 소포 분류'), findsNothing);

    await debugStep(tester, '다음 대기 신청으로 밀기', () async {
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
    });

    // 근무일이 빠른 순으로 정렬돼 있어 두 번째는 6일 뒤 근무다.
    expect(find.text('하남동 물류센터 소포 분류'), findsOneWidget);
    expect(find.text('수완동 마트 진열 보조'), findsNothing);
    final secondWorkDay = DateTime.now().add(const Duration(days: 6));
    expect(find.text(dateLabel(secondWorkDay)), findsOneWidget);

    await debugStep(tester, '이전 대기 신청으로 되밀기', () async {
      await tester.drag(find.byType(PageView), const Offset(400, 0));
    });

    expect(find.text('수완동 마트 진열 보조'), findsOneWidget);
  });

  testWidgets('띠는 가장 급한 한 건과 나머지 건수를 보여준다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    // 아직 자리가 안 났으면 근무일이 가장 빠른 건을 대표로 세운다.
    expect(find.textContaining('대기 3번'), findsOneWidget);
    expect(find.text('외 2건'), findsOneWidget);

    await debugStep(tester, '자리 날 때까지 새로고침', () async {
      await tester.tap(find.byKey(waitlistBannerKey));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('대기 상태 새로고침'));
        await tester.pumpAndSettle();
      }
      await tester.tapAt(const Offset(10, 10)); // 시트 밖을 눌러 닫는다
    });

    // 상세를 열지 않고 띠만 봐도 자리가 났는지 알 수 있어야 한다.
    expect(find.text('자리 났어요 · 수락하기'), findsOneWidget);
  });

  testWidgets('수락하면 그 건만 사라지고 남은 대기는 그대로 있다', (tester) async {
    await _openWaitlistSheet(tester);

    await debugStep(tester, '자리 발생까지 새로고침', () async {
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('대기 상태 새로고침'));
        await tester.pumpAndSettle();
      }
    });

    expect(find.text('자리 났어요'), findsOneWidget);

    await tapVisible(tester, find.text('근무 수락'));
    expect(find.text('근무를 수락할까요?'), findsOneWidget);

    await debugStep(tester, '수락 확정', () async {
      await tester.tap(find.text('수락하기'));
    });

    expect(find.text('근무를 수락했어요.'), findsOneWidget);
    // 수락한 건만 목록에서 빠진다. 남은 대기가 있으므로 시트는 열려 있다.
    expect(find.text('수완동 마트 진열 보조'), findsNothing);
    expect(find.text('하남동 물류센터 소포 분류'), findsOneWidget);
    expect(find.byKey(waitlistBannerKey), findsOneWidget);
  });
}
