@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/job_application_flow_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('일자리 상세 확인부터 신청 확정과 목록 복귀까지 완료한다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);

    const jobTitle = '하남동 물류센터 소포 분류';
    await scrollTo(tester, find.text(jobTitle));

    await debugStep(tester, '일자리 상세 열기', () async {
      await tester.tap(find.text(jobTitle).first);
    });

    expect(find.text('신청 전에 확인해요'), findsOneWidget);
    expect(find.text('하남산단 6번로 12\n광산구 하남동'), findsOneWidget);
    expect(find.text('54,000원\n퇴근 확인 후 바로 지급'), findsOneWidget);
    expect(find.text('정원 4명 · 1자리 남음'), findsOneWidget);
    expect(find.text('하남물류센터\n연락처 인증 완료'), findsOneWidget);

    await debugStep(tester, '신청 전 확인 화면 이동', () async {
      await tester.tap(find.widgetWithText(FilledButton, '이 일 신청하기'));
    });

    expect(find.text('신청 전 확인'), findsOneWidget);
    expect(find.text('이 일자리를 신청할까요?'), findsOneWidget);

    await debugStep(tester, '일자리 신청 확정', () async {
      await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    });

    expect(find.text('근무가 확정됐어요!'), findsOneWidget);
    expect(find.text(jobTitle), findsOneWidget);

    await debugStep(tester, '신청 완료 후 목록 복귀', () async {
      await tester.tap(find.widgetWithText(FilledButton, '홈으로 돌아가기'));
    });

    // 신청을 시작한 "일자리 찾기" 탭(1번)으로 그대로 돌아와야 한다.
    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 1);
    expect(find.text('근무가 확정됐어요!'), findsNothing);
  });

  testWidgets('신청 전 확인 화면에서 돌아갈 수 있다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);

    const jobTitle = '하남동 물류센터 소포 분류';
    await scrollTo(tester, find.text(jobTitle));
    await tester.tap(find.text(jobTitle).first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, '이 일 신청하기'));
    await tester.pumpAndSettle();

    await debugStep(tester, '신청 취소 후 목록 화면 복귀', () async {
      await tester.tap(find.text('돌아가기'));
    });

    expect(find.text('근무가 확정됐어요!'), findsNothing);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text(jobTitle), findsOneWidget);
  });
}
