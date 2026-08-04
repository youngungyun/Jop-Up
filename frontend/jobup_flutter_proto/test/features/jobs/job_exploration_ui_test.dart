@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/jobs/job_exploration_ui_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/theme/app_theme.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  testWidgets('일자리 찾기 첫 화면에 필터와 공고 목록을 함께 표시한다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);

    // 이 탭은 공고 목록 전용이므로 스크롤 없이 필터와 목록이 바로 보여야 한다.
    expect(find.widgetWithText(ChoiceChip, '전체'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '오늘'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '오전'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '신청 가능'), findsOneWidget);
    expect(find.text('3개의 일자리를 찾았어요'), findsOneWidget);

    final selectedChip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '전체'),
    );
    final unselectedChip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '오늘'),
    );
    expect(selectedChip.selectedColor, blueSoft);
    expect(selectedChip.labelStyle?.color, ink);
    expect(unselectedChip.backgroundColor, paper);
    expect(unselectedChip.labelStyle?.color, ink);
  });

  testWidgets('공고 상세에서 필수 정보를 확인한다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);

    const title = '하남동 물류센터 소포 분류';
    await scrollTo(tester, find.text(title));
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();

    expect(find.text('하남산단 6번로 12\n광산구 하남동'), findsOneWidget);
    expect(find.text('정원 4명 · 1자리 남음'), findsOneWidget);
    expect(find.text('특별한 자격 조건이 없어요'), findsOneWidget);
    expect(find.text('하남물류센터\n연락처 인증 완료'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '이 일 신청하기'), findsOneWidget);
  });
}
