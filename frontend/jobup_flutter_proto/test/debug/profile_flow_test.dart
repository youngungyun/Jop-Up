@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/profile_flow_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_work_preference_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/work_preference_providers.dart';

import 'debug_test_harness.dart';

void main() {
  // 선택지 문구는 서버 카탈로그 값이다. 위젯 테스트는 네트워크를 막으므로
  // Mock Repository를 주입해야 화면이 오류 상태로 떨어지지 않는다.
  const weekdayAfternoon = '평일 오후 (12시~18시)';

  testWidgets('프로필 수정 화면에서 가능한 시간을 수정하고 저장한다', (tester) async {
    final repository = MockWorkPreferenceRepository();
    await pumpDebugApp(
      tester,
      buildScope: (baseScope) => ProviderScope(
        overrides: [
          ...baseScope.overrides,
          workPreferenceRepositoryProvider.overrideWithValue(repository),
        ],
        child: baseScope.child,
      ),
    );
    await openBottomTab(tester, '내 정보');

    await debugStep(tester, '프로필 수정 화면 열기', () async {
      await tester.tap(find.byTooltip('프로필 수정'));
    });

    expect(find.text('프로필 수정'), findsOneWidget);
    expect(find.text('이름'), findsOneWidget);
    expect(find.text('연락처'), findsOneWidget);

    await scrollTo(tester, find.text('가능한 시간과 선호하는 일'));
    await debugStep(tester, '가능한 시간 편집 화면 열기', () async {
      await tester.tap(find.text('가능한 시간과 선호하는 일'));
    });

    expect(find.text('언제 일할 수 있으세요?'), findsOneWidget);
    final chip = find.widgetWithText(FilterChip, weekdayAfternoon);
    await scrollTo(tester, chip);
    expect(tester.widget<FilterChip>(chip).selected, isFalse);

    await debugStep(tester, '$weekdayAfternoon 선택', () async {
      await tapVisible(tester, chip);
    });
    expect(tester.widget<FilterChip>(chip).selected, isTrue);

    // 선택지가 18개로 늘어나 저장 버튼이 ListView의 지연 생성 범위 밖에 있다.
    // 먼저 스크롤해 버튼을 만들어야 누를 수 있다.
    final saveButton = find.widgetWithText(FilledButton, '저장하기');
    await scrollTo(tester, saveButton);
    await debugStep(tester, '가능한 시간 저장', () async {
      await tester.tap(saveButton);
    });

    expect(find.text('프로필 수정'), findsOneWidget);
    expect(find.text('일할 수 있는 시간과 조건을 저장했어요.'), findsOneWidget);
    expect(
      await repository.getMyWorkTimes(),
      hasLength(1),
      reason: '저장 요청이 서버에 실제로 반영돼야 한다',
    );
  });
}
