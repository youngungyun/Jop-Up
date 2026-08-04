@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/profile/profile_tutorial_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/profile/models/profile_tutorial_step.dart';
import 'package:jobup_flutter_proto/src/features/profile/widgets/profile_tutorial_overlay.dart';

import '../../debug/debug_test_harness.dart';

void main() {
  testWidgets('가입을 막 마친 회원은 내 정보 탭에서 등록 안내를 받는다', (tester) async {
    await pumpDebugApp(tester, isNewMember: true);

    // 안내는 첫 탭(내 일정)이 아니라 내 정보 탭에서 떠야 한다.
    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 3);

    expect(
      find.byKey(
        profileTutorialBubbleKey(ProfileTutorialStep.interestDistrict),
      ),
      findsOneWidget,
    );
    expect(find.text('1 / 4'), findsOneWidget);

    // 설명만 늘어놓지 않고 지금 채워 보자고 권해야 한다.
    expect(find.textContaining('넣어 볼까요?'), findsOneWidget);
    expect(find.text('그 동네 일자리부터 보여드려요.'), findsOneWidget);
    expect(find.text('동네 넣으러 가기'), findsOneWidget);
  });

  testWidgets('권유를 받아들이면 등록 화면으로 가고, 돌아오면 다음 항목을 짚는다', (tester) async {
    await pumpDebugApp(tester, isNewMember: true);

    await debugStep(tester, '관심 지역 등록하러 가기', () async {
      await tester.tap(find.byKey(profileTutorialActionKey));
    });

    // 안내가 가리키던 그 화면이 열려야 한다.
    expect(find.text('일하고 싶은 지역'), findsOneWidget);

    await debugStep(tester, '등록 화면에서 돌아오기', () async {
      await tester.pageBack();
    });

    // 방금 채우고 온 항목을 다시 짚지 않고 다음으로 넘어간다.
    expect(
      find.byKey(profileTutorialBubbleKey(ProfileTutorialStep.certificate)),
      findsOneWidget,
    );
    expect(find.text('2 / 4'), findsOneWidget);
  });

  testWidgets('네 항목을 차례로 짚고 나면 안내가 닫힌다', (tester) async {
    await pumpDebugApp(tester, isNewMember: true);

    for (final step in ProfileTutorialStep.values) {
      expect(
        find.byKey(profileTutorialBubbleKey(step)),
        findsOneWidget,
        reason: '${step.name} 단계 말풍선이 보여야 합니다.',
      );
      expect(find.text('${step.index + 1} / 4'), findsOneWidget);

      await debugStep(tester, '${step.name} 단계 넘기기', () async {
        await tester.tap(find.byKey(profileTutorialNextKey));
      });
    }

    // 마지막 단계에서 넘기면 막이 사라지고 프로필 화면이 그대로 남는다.
    expect(find.byKey(profileTutorialNextKey), findsNothing);
    expect(find.text('관심 지역'), findsOneWidget);
  });

  testWidgets('건너뛰기를 누르면 안내가 바로 닫힌다', (tester) async {
    await pumpDebugApp(tester, isNewMember: true);

    await debugStep(tester, '안내 건너뛰기', () async {
      await tester.tap(find.byKey(profileTutorialSkipKey));
    });

    expect(find.byKey(profileTutorialSkipKey), findsNothing);
    expect(find.text('1 / 4'), findsNothing);
  });

  testWidgets('한 번 닫은 안내는 탭을 옮겼다 돌아와도 다시 뜨지 않는다', (tester) async {
    await pumpDebugApp(tester, isNewMember: true);

    await debugStep(tester, '안내 건너뛰기', () async {
      await tester.tap(find.byKey(profileTutorialSkipKey));
    });

    await openBottomTab(tester, '내 일정');
    await openBottomTab(tester, '내 정보');

    expect(find.byKey(profileTutorialSkipKey), findsNothing);
  });

  testWidgets('기존 회원에게는 안내가 뜨지 않는다', (tester) async {
    await pumpDebugApp(tester);

    // 기본 탭은 내 일정 그대로이고 막도 없다.
    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.selectedIndex, 0);

    await openBottomTab(tester, '내 정보');
    expect(find.byKey(profileTutorialSkipKey), findsNothing);
  });
}
