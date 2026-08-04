@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/worker_survey_flow_test.dart --run-skipped')
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/features/survey/data/mock_worker_survey_repository.dart';
import 'package:jobup_flutter_proto/src/features/survey/data/worker_survey_repository.dart';
import 'package:jobup_flutter_proto/src/features/survey/models/worker_survey.dart';
import 'package:jobup_flutter_proto/src/features/survey/providers/worker_survey_providers.dart';

import 'debug_test_harness.dart';

void main() {
  testWidgets('기본값(모두 예) 그대로 제출하면 완료 표시로 바뀐다', (tester) async {
    await pumpDebugAppAsEmployer(tester);

    await debugStep(tester, '공고 상세 열기', () async {
      await tester.tap(find.text('송정동 반찬가게 포장 보조'));
    });

    // 확정자 명단이 접힘선 아래라, 두 사람의 평가 버튼이 모두 만들어지도록 굴린다.
    await scrollTo(tester, find.text('이철수'));
    expect(find.widgetWithText(TextButton, '평가하기'), findsNWidgets(2));

    await debugStep(tester, '김영희 평가하기 열기', () async {
      await tapVisible(tester, find.widgetWithText(TextButton, '평가하기').first);
    });
    expect(find.text('근로자 평가'), findsOneWidget);
    expect(find.text('1. 공고에 적힌 조건대로 성실히 일했나요?'), findsOneWidget);
    expect(find.text('2. 이 근로자와 다시 일하시겠어요?'), findsOneWidget);
    expect(find.text('3. 약속된 시간에 출근했나요?'), findsOneWidget);

    await debugStep(tester, '기본값 그대로 제출', () async {
      await tapVisible(tester, find.text('보내기'));
    });

    expect(find.text('근로자 평가'), findsNothing);
    expect(find.text('평가를 보냈어요.'), findsOneWidget);
    expect(find.text('평가 완료'), findsOneWidget);
    expect(find.widgetWithText(TextButton, '평가하기'), findsOneWidget);
  });

  testWidgets('일부 문항을 아니오로 바꿔도 제출할 수 있다', (tester) async {
    await pumpDebugAppAsEmployer(tester);

    await tester.tap(find.text('송정동 반찬가게 포장 보조'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(TextButton, '평가하기').first);
    await tester.pumpAndSettle();

    await debugStep(tester, '두 번째 문항을 아니오로 변경', () async {
      final question2 = find.byKey(const Key('survey-question-2'));
      await tapVisible(
        tester,
        find.descendant(of: question2, matching: find.text('아니오')),
      );
    });

    await debugStep(tester, '평가 제출', () async {
      await tapVisible(tester, find.text('보내기'));
    });

    expect(find.text('평가 완료'), findsOneWidget);
  });

  testWidgets('닫기 버튼으로 건너뛰면 완료 처리되지 않는다', (tester) async {
    await pumpDebugAppAsEmployer(tester);

    await tester.tap(find.text('송정동 반찬가게 포장 보조'));
    await tester.pumpAndSettle();

    await debugStep(tester, '이철수 평가하기 열기', () async {
      await tapVisible(tester, find.widgetWithText(TextButton, '평가하기').last);
    });

    await debugStep(tester, '닫기 버튼으로 건너뛰기', () async {
      await tester.tap(find.byTooltip('평가 건너뛰기'));
    });

    expect(find.text('평가 완료'), findsNothing);
    expect(find.widgetWithText(TextButton, '평가하기'), findsNWidgets(2));
  });

  testWidgets('제출 중 버튼을 다시 눌러도 Repository는 한 번만 호출된다', (tester) async {
    final repository = _SlowWorkerSurveyRepository();
    await pumpDebugAppAsEmployer(
      tester,
      buildScope: (baseScope) => ProviderScope(
        overrides: [
          ...baseScope.overrides,
          workerSurveyRepositoryProvider.overrideWithValue(repository),
        ],
        child: baseScope.child,
      ),
    );

    await tester.tap(find.text('송정동 반찬가게 포장 보조'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.widgetWithText(TextButton, '평가하기').first);
    await tester.pumpAndSettle();

    // 두 번 연속 탭이 이 테스트의 요지라 사이에 pump를 넣지 않는다.
    // 대신 누르기 전에 버튼을 화면 안으로 옮겨 둔다.
    await tester.ensureVisible(find.text('보내기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('보내기'));
    await tester.tap(find.text('보내기'));
    expect(repository.submitCallCount, 1, reason: '두 번째 탭은 가드되어야 한다');

    repository.releasePendingSubmit();
    await tester.pumpAndSettle();
    expect(find.text('평가를 보냈어요.'), findsOneWidget);
  });
}

class _SlowWorkerSurveyRepository implements WorkerSurveyRepository {
  final _delegate = MockWorkerSurveyRepository();
  int submitCallCount = 0;
  Completer<void>? _gate;

  @override
  Future<bool> hasSubmitted({
    required String postingId,
    required String applicantId,
  }) => _delegate.hasSubmitted(postingId: postingId, applicantId: applicantId);

  @override
  Future<void> submit(WorkerSurveyDraft draft) async {
    submitCallCount++;
    _gate = Completer<void>();
    await _gate!.future;
    return _delegate.submit(draft);
  }

  void releasePendingSubmit() => _gate?.complete();
}
