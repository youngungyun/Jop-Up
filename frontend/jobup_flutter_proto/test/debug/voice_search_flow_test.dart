import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/home_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/voice_assistant_mascot.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/voice_record_button.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('음성 검색의 듣기 상태를 켜고 끌 수 있다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);

    await debugStep(tester, '음성 검색 열기', () async {
      await tester.tap(find.byKey(voiceSearchButtonKey));
    });

    expect(find.text('어떤 일을 찾으세요?'), findsOneWidget);
    expect(find.text('눌러서 말하기'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.idle.imageKey), findsOneWidget);

    // 글꼴을 키운 뒤로 녹음 버튼이 시트 접힘선 아래에 놓인다. 시트가
    // 스크롤되므로 실제 사용에는 문제가 없고, 누르기 전에 올려 두기만 하면
    // 된다. 듣기 상태는 계속 움직이는 애니메이션이라 pumpAndSettle은 쓰지
    // 않는다 — 멈추지 않아 시간 초과로 끝난다.
    await tester.ensureVisible(find.widgetWithText(FilledButton, '눌러서 말하기'));
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, '눌러서 말하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('듣고 있어요…'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.listening.imageKey), findsOneWidget);
    expect(find.byKey(voiceListeningWaveKey), findsOneWidget);

    List<double> waveMatrix() => List<double>.of(
      tester
          .widget<Transform>(find.byKey(voiceListeningWaveKey))
          .transform
          .storage,
    );
    await tester.pump(const Duration(milliseconds: 500));
    final firstWave = waveMatrix();
    await tester.pump(const Duration(milliseconds: 170));
    final nextWave = waveMatrix();
    expect(nextWave, isNot(equals(firstWave)));

    await tester.tap(find.widgetWithText(FilledButton, '듣고 있어요…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.text('눌러서 말하기'), findsOneWidget);
    expect(find.byKey(VoiceAssistantState.idle.imageKey), findsOneWidget);
  });

  testWidgets('디버그 모션 미리보기에서 상황별 비서 상태를 확인할 수 있다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);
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

  testWidgets('대기 상태 캐릭터는 진입 모션 뒤에도 작게 계속 움직인다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);
    await tester.tap(find.byKey(voiceSearchButtonKey));
    await tester.pumpAndSettle();

    List<double> motionMatrix() => List<double>.of(
      tester
          .widget<Transform>(find.byKey(VoiceAssistantState.idle.motionKey))
          .transform
          .storage,
    );

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 240));
    final firstMotion = motionMatrix();
    await tester.pump(const Duration(milliseconds: 240));
    final nextMotion = motionMatrix();

    expect(nextMotion, isNot(equals(firstMotion)));
  });

  testWidgets('추천 문장을 선택하면 신청 가능 필터가 적용된다', (tester) async {
    await pumpDebugApp(tester);
    await openJobsTab(tester);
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
