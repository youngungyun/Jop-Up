@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/schedule_flow_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('오늘 근무를 보여주고 날짜를 골라 다른 날로 옮긴다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    // 처음 열면 오늘이 골라져 있고 오늘 근무가 보인다.
    expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);
    expect(find.text('출근 인증하기'), findsOneWidget);

    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    await debugStep(tester, '내일 날짜 선택', () async {
      await goToScheduleDate(tester, tomorrow);
    });

    expect(find.text('수완동 마트 진열 보조'), findsOneWidget);
    expect(find.text('송정동 반찬가게 포장 보조'), findsNothing);

    await debugStep(tester, '오늘로 복귀', () async {
      await goToScheduleDate(tester, today, fromDate: tomorrow);
    });

    expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);
  });

  testWidgets('근무가 없는 날은 휴식일이라고 알려준다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    // 확정 근무는 오늘부터 사흘간만 있으므로, 다음 주로 넘기면 비어 있다.
    await debugStep(tester, '다음 주로 이동', () async {
      await tester.tap(find.byTooltip('다음 주'));
    });

    expect(find.text('이 날은\n휴식일!'), findsOneWidget);
    expect(find.text('출근 인증하기'), findsNothing);
  });

  testWidgets('확정된 신청을 내 일정에서 취소한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);
    await tapVisible(tester, find.text('신청 취소'));

    expect(find.text('신청을 취소할까요?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '신청 취소'));
    await tester.pumpAndSettle();

    expect(find.text('신청을 취소했어요.'), findsOneWidget);
    expect(find.text('송정동 반찬가게 포장 보조'), findsNothing);
  });

  testWidgets('지난 근무는 그 날짜 칸에서 정산 상세까지 열린다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 일정');

    // 지난 근무는 정산 내역에서 오므로 고정 날짜(2026-07-20)에 놓인다.
    await debugStep(tester, '지난 근무가 있는 날로 이동', () async {
      await goToScheduleDate(tester, DateTime(2026, 7, 20));
    });

    expect(find.text('신창동 꽃가게 포장'), findsOneWidget);

    await debugStep(tester, '정산 상세 열기', () async {
      await tester.tap(find.text('신창동 꽃가게 포장'));
    });

    expect(find.text('닫기'), findsOneWidget);
  });
}
