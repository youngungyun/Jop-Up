import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/home_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/voice_assistant_mascot.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('음성 검색의 듣기 상태를 켜고 끌 수 있다', (tester) async {
    await pumpDebugApp(tester);

    await debugStep(tester, '음성 검색 열기', () async {
      await tester.tap(find.byKey(voiceSearchButtonKey));
    });

    expect(find.text('어떤 일을 찾으세요?'), findsOneWidget);
    expect(find.text('눌러서 말하기'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.idle.imageKey), findsOneWidget);

    await debugStep(tester, '음성 듣기 시작', () async {
      await tester.tap(find.widgetWithText(FilledButton, '눌러서 말하기'));
    });
    expect(find.text('듣고 있어요…'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.listening.imageKey), findsOneWidget);

    await debugStep(tester, '음성 듣기 중지', () async {
      await tester.tap(find.widgetWithText(FilledButton, '듣고 있어요…'));
    });
    expect(find.text('눌러서 말하기'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.idle.imageKey), findsOneWidget);
  });

  testWidgets('디버그 모션 미리보기에서 상황별 비서 상태를 확인할 수 있다', (tester) async {
    await pumpDebugApp(tester);
    await tester.tap(find.byKey(voiceSearchButtonKey));
    await tester.pumpAndSettle();

    for (final state in [
      VoiceAssistantState.searching,
      VoiceAssistantState.answering,
      VoiceAssistantState.apology,
    ]) {
      await debugStep(tester, '${state.previewLabel} 모션 확인', () async {
        await tester.tap(find.byKey(state.previewKey));
      });
      expect(find.byKey(state.imageKey), findsOneWidget);
      expect(find.text(state.message), findsOneWidget);
    }
  });

  testWidgets('추천 문장을 선택하면 신청 가능 필터가 적용된다', (tester) async {
    await pumpDebugApp(tester);
    await tester.tap(find.byKey(voiceSearchButtonKey));
    await tester.pumpAndSettle();

    await debugStep(tester, '신청 가능 추천 문장 선택', () async {
      await tester.tap(find.text('제가 신청할 수 있는 일만 보여줘'));
    });

    expect(find.text('어떤 일을 찾으세요?'), findsNothing);
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, JobFilter.available.label),
    );
    expect(chip.selected, isTrue);
  });
}
