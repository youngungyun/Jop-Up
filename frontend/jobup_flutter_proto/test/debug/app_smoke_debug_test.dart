@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/app_smoke_debug_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'debug_test_harness.dart';

void main() {
  group('앱 스모크 디버그', () {
    testWidgets('앱이 예외 없이 시작된다', (tester) async {
      await pumpDebugApp(tester);

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      // 앱바에는 제목이 없다. 첫 탭인 "내 일정"이 그려졌는지로 부팅을 확인한다.
      expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);

      // 화면 문구 탐색이 필요할 때 아래 주석을 해제하세요.
      // dumpVisibleText(tester);
    });

    testWidgets('하단 탭을 모두 이동할 수 있다', (tester) async {
      await pumpDebugApp(tester);

      const destinations = <String, String>{
        '내 일정': '출근 인증하기',
        '일자리 찾기': '3개의 일자리를 찾았어요',
        '알림': '새 알림이 없어요.',
        '내 정보': '광주광역시 광산구\n본인 확인 완료',
      };

      for (final entry in destinations.entries) {
        await debugStep(tester, '${entry.key} 탭 이동', () async {
          await tester.tap(find.text(entry.key).last);
        });
        expect(find.text(entry.value), findsOneWidget);
      }
    });

    testWidgets('일자리 필터 선택 결과를 확인한다', (tester) async {
      await pumpDebugApp(tester);
      await openJobsTab(tester);

      // 필터칩이 목록 맨 위에 있어 스크롤 없이 바로 누를 수 있다.
      await debugStep(tester, '오늘 필터 선택', () async {
        await tester.tap(find.widgetWithText(ChoiceChip, '오늘'));
      });

      expect(find.text('하남동 물류센터 소포 분류'), findsOneWidget);
      expect(find.text('수완동 마트 진열 보조'), findsNothing);
    });
  });
}
