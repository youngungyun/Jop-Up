@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/jobs/job_application_result_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_application_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/waitlist_preview_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job_application.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/waitlist_preview.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_application_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/waitlist_preview_providers.dart';

void main() {
  testWidgets('마감된 공고 신청 결과로 대기 순번을 표시한다', (tester) async {
    await _openApplication(
      tester,
      _ResultApplicationRepository(
        const JobApplicationWaitlisted(applicationId: 'wait-1', position: 3),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();

    expect(find.text('대기 3번으로 등록됐어요'), findsOneWidget);
    expect(find.text('신청 취소하기'), findsOneWidget);
  });

  testWidgets('대기 신청 성공 후 내 일정의 대기 목록을 다시 불러온다', (tester) async {
    final waitlistRepository = _CountingWaitlistRepository();
    await _openApplication(
      tester,
      _ResultApplicationRepository(
        const JobApplicationWaitlisted(applicationId: 'wait-1', position: 3),
      ),
      waitlistRepository: waitlistRepository,
    );
    final callsBeforeSubmit = waitlistRepository.calls;

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();

    expect(waitlistRepository.calls, greaterThan(callsBeforeSubmit));
  });

  testWidgets('신청 불가 사유를 서버 결과 그대로 표시한다', (tester) async {
    await _openApplication(
      tester,
      _ResultApplicationRepository(
        const JobApplicationUnavailable(reason: '필수 자격증이 등록되어 있지 않아요.'),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();

    expect(find.text('지금은 신청할 수 없어요'), findsOneWidget);
    expect(find.text('필수 자격증이 등록되어 있지 않아요.'), findsOneWidget);
    expect(find.text('신청 취소하기'), findsNothing);
  });

  testWidgets('확정 또는 대기 신청을 확인 후 취소한다', (tester) async {
    final repository = _ResultApplicationRepository(
      const JobApplicationConfirmed(applicationId: 'confirmed-1'),
    );
    await _openApplication(tester, repository);

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('신청 취소하기'));
    await tester.pumpAndSettle();

    expect(find.text('신청을 취소할까요?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '신청 취소'));
    await tester.pumpAndSettle();

    expect(repository.cancelledApplicationId, 'confirmed-1');
    expect(find.text('신청을 취소했어요.'), findsOneWidget);
  });

  testWidgets('신청 실패 후 같은 요청을 다시 시도한다', (tester) async {
    final repository = _FailOnceApplicationRepository();
    await _openApplication(tester, repository);

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();

    expect(find.text('신청 결과를 확인하지 못했어요'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '다시 시도'));
    await tester.pumpAndSettle();

    expect(repository.applyCallCount, 2);
    expect(find.text('근무가 확정됐어요!'), findsOneWidget);
  });

  testWidgets('확정 화면에서 다른 신청 결과를 미리 본다', (tester) async {
    await _openApplication(
      tester,
      _ResultApplicationRepository(
        const JobApplicationConfirmed(applicationId: 'preview-1'),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, '신청하기'));
    await tester.pumpAndSettle();
    expect(find.text('근무가 확정됐어요!'), findsOneWidget);

    await tester.tap(find.text('다른 신청 결과 미리보기'));
    await tester.pumpAndSettle();
    expect(find.text('개발용 신청 결과 미리보기'), findsOneWidget);

    await tester.tap(find.text('대기 결과 보기'));
    await tester.pumpAndSettle();
    expect(find.text('대기 3번으로 등록됐어요'), findsOneWidget);

    await tester.tap(find.text('다른 신청 결과 미리보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('신청 불가 결과 보기'));
    await tester.pumpAndSettle();
    expect(find.text('지금은 신청할 수 없어요'), findsOneWidget);

    await tester.tap(find.text('다른 신청 결과 미리보기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('오류 결과 보기'));
    await tester.pumpAndSettle();
    expect(find.text('신청 결과를 확인하지 못했어요'), findsOneWidget);
  });
}

Future<void> _openApplication(
  WidgetTester tester,
  JobApplicationRepository repository, {
  WaitlistPreviewRepository? waitlistRepository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 844);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
        jobApplicationRepositoryProvider.overrideWithValue(repository),
        if (waitlistRepository != null)
          waitlistPreviewRepositoryProvider.overrideWithValue(
            waitlistRepository,
          ),
      ],
      child: const JobUpApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('카카오로 로그인'));
  await tester.pumpAndSettle();

  // 로그인 직후 첫 탭은 "내 일정"이라 공고 목록으로 먼저 옮겨야 한다.
  await tester.tap(find.text('일자리 찾기').last);
  await tester.pumpAndSettle();

  const jobTitle = '하남동 물류센터 소포 분류';
  await tester.scrollUntilVisible(
    find.text(jobTitle),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(jobTitle).first);
  await tester.pumpAndSettle();

  // 상세 바텀시트가 길어 신청 버튼이 접힘선 아래에 있을 수 있다.
  final applyButton = find.widgetWithText(FilledButton, '이 일 신청하기');
  await tester.ensureVisible(applyButton);
  await tester.pumpAndSettle();
  await tester.tap(applyButton);
  await tester.pumpAndSettle();
}

class _CountingWaitlistRepository implements WaitlistPreviewRepository {
  var calls = 0;

  @override
  Future<List<WaitlistPreview>> getWaitlistPreviews() async {
    calls++;
    return const [];
  }

  @override
  Future<void> acceptOffer(String id) async {}

  @override
  Future<void> rejectOffer(String id) async {}
}

class _ResultApplicationRepository implements JobApplicationRepository {
  _ResultApplicationRepository(this.outcome);

  final JobApplicationOutcome outcome;
  String? cancelledApplicationId;

  @override
  Future<JobApplicationOutcome> apply(Job job) async => outcome;

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    cancelledApplicationId = applicationId;
    return const JobApplicationCancelled();
  }
}

class _FailOnceApplicationRepository implements JobApplicationRepository {
  var applyCallCount = 0;

  @override
  Future<JobApplicationOutcome> apply(Job job) async {
    applyCallCount += 1;
    if (applyCallCount == 1) throw StateError('일시적인 신청 오류');
    return const JobApplicationConfirmed(applicationId: 'retry-1');
  }

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    return const JobApplicationCancelled();
  }
}
