@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/settlement_flow_test.dart --run-skipped')
library;

import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('프로필에서 정산 내역 화면을 열고 상세 팝업까지 확인한다', (tester) async {
    await pumpDebugApp(tester);
    await openBottomTab(tester, '내 정보');

    await scrollTo(tester, find.text('정산 내역 보기'));
    await debugStep(tester, '정산 내역 화면 열기', () async {
      await tester.tap(find.text('정산 내역 보기'));
    });

    expect(find.text('정산 내역'), findsOneWidget);
    expect(find.text('최근 정산 내역 합계'), findsOneWidget);
    expect(find.text('486,000원'), findsOneWidget);

    await debugStep(tester, '정산 내역 한 건 상세 열기', () async {
      // 목록이 길어 마지막 항목은 굴려야 만들어진다.
      await scrollTo(tester, find.text('신창동 꽃가게 포장'));
      await tester.tap(find.text('신창동 꽃가게 포장'));
    });

    expect(find.text('39,000원'), findsWidgets);
    expect(find.text('지급 완료'), findsWidgets);
    expect(find.text('닫기'), findsOneWidget);

    await debugStep(tester, '상세 팝업 닫기', () async {
      await tester.tap(find.text('닫기'));
    });

    expect(find.text('닫기'), findsNothing);
    expect(find.text('정산 내역'), findsOneWidget);
  });
}
