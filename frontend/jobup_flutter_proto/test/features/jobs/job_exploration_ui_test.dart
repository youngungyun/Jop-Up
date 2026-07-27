import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  testWidgets('등록 주소 기준 목록과 필터를 한 화면에 표시한다', (tester) async {
    await pumpDebugApp(tester);

    expect(find.text('등록한 주소의 행정구역이 자동 적용돼요'), findsOneWidget);

    await scrollTo(tester, find.text('내 동네 일자리를 찾아보세요'));

    expect(find.text('등록 주소 기준'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '전체'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '오늘'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '오전'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '신청 가능한 일만'), findsOneWidget);
    expect(find.text('3개의 일자리를 찾았어요'), findsOneWidget);
  });

  testWidgets('공고 상세에서 필수 정보를 확인한다', (tester) async {
    await pumpDebugApp(tester);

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
