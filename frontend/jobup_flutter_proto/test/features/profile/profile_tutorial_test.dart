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
    expect(find.textContaining('일하고 싶은 동네'), findsOneWidget);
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
