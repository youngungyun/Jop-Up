import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  const screenSizes = <String, Size>{
    '초소형 화면': Size(320, 568),
    '소형 안드로이드': Size(360, 640),
    '일반 모바일': Size(390, 844),
    '앱 최대 너비': Size(520, 900),
  };

  for (final entry in screenSizes.entries) {
    testWidgets(
      '${entry.key}(${entry.value.width.toInt()}px) 레이아웃에 overflow가 없다',
      (tester) async {
        await pumpDebugApp(tester, logicalSize: entry.value);

        for (final tab in ['내 일정', '일자리 찾기', '알림', '내 정보']) {
          await debugStep(tester, '${entry.key} - $tab 렌더링', () async {
            await tester.tap(find.text(tab).last);
          });
        }
      },
    );
  }
}
