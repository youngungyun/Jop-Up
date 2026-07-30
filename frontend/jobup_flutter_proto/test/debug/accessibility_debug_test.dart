import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('핵심 내비게이션과 작업 버튼에 접근 가능한 이름이 있다', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDebugApp(tester);

      for (final label in ['내 일정', '일자리 찾기', '알림', '내 정보']) {
        expect(
          find.bySemanticsLabel(RegExp('.*$label.*')),
          findsWidgets,
          reason: '$label 내비게이션의 접근성 이름이 필요합니다.',
        );
      }

      // 음성 검색 버튼은 공고 목록 탭에만 떠 있다.
      await openJobsTab(tester);
      expect(find.bySemanticsLabel(RegExp('.*말로 일자리 찾아보기.*')), findsWidgets);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('핵심 화면의 터치 대상이 Android 최소 크기를 충족한다', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await pumpDebugApp(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });
}
