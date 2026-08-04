@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/jobs/job_detail_sheet_test.dart --run-skipped')
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_router.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_jobs.dart';
import 'package:jobup_flutter_proto/src/features/jobs/job_application_flow.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_application_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

void main() {
  testWidgets('공고 상세를 불러오는 동안 로딩을 표시한 뒤 내용을 보여준다', (tester) async {
    final repository = _ControlledJobRepository();
    await tester.pumpWidget(_testApp(repository));

    await tester.tap(find.text('상세 열기'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.detailCompleter.complete(jobs.first);
    await tester.pumpAndSettle();

    expect(find.text(jobs.first.title), findsOneWidget);
    expect(find.text('이 일 신청하기'), findsOneWidget);
  });

  testWidgets('공고 상세 조회 실패 후 다시 시도할 수 있다', (tester) async {
    final repository = _RetryJobRepository();
    await tester.pumpWidget(_testApp(repository));

    await tester.tap(find.text('상세 열기'));
    await tester.pumpAndSettle();

    expect(find.text('공고 상세 정보를 불러오지 못했어요.'), findsOneWidget);

    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();

    expect(repository.detailCalls, 2);
    expect(find.text(jobs.first.title), findsOneWidget);
  });

  testWidgets('이미 신청한 공고는 상세에서 다시 신청할 수 없다', (tester) async {
    await tester.pumpWidget(_testApp(const MockJobRepository(), applied: true));

    await tester.tap(find.text('상세 열기'));
    await tester.pumpAndSettle();

    expect(find.text('이미 신청한 공고예요'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '이미 신청한 공고예요'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('남은 자리가 없으면 대기 신청 가능 여부를 안내한다', (tester) async {
    await tester.pumpWidget(_testApp(const _ZeroSlotJobRepository()));

    await tester.tap(find.text('상세 열기'));
    await tester.pumpAndSettle();

    expect(find.text('0자리 남음'), findsOneWidget);
    expect(find.text('대기 신청 가능'), findsOneWidget);
    expect(find.text('자리가 나면 순서대로 알려드려요.'), findsOneWidget);

    final applyButton = find.widgetWithText(FilledButton, '대기 신청하기');
    await tester.ensureVisible(applyButton);
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    expect(find.text('이 일자리에 대기 신청할까요?'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '대기 신청하기'), findsOneWidget);
  });
}

Widget _testApp(JobRepository repository, {bool applied = false}) =>
    ProviderScope(
      overrides: [
        jobRepositoryProvider.overrideWithValue(repository),
        if (applied)
          activeJobApplicationsProvider.overrideWith(
            _RecordedApplicationsController.new,
          ),
      ],
      child: MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showJobSheet(context, jobs.first.id),
                child: const Text('상세 열기'),
              ),
            ),
          ),
        ),
      ),
    );

class _RecordedApplicationsController extends ActiveJobApplicationsController {
  @override
  Map<String, String> build() => {jobs.first.id: 'application-1'};
}

class _ControlledJobRepository implements JobRepository {
  final detailCompleter = Completer<Job>();

  @override
  Future<Job> getJob(String id) => detailCompleter.future;

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async => jobs;
}

class _RetryJobRepository implements JobRepository {
  int detailCalls = 0;

  @override
  Future<Job> getJob(String id) async {
    detailCalls++;
    if (detailCalls == 1) throw StateError('일시적인 조회 실패');
    return jobs.first;
  }

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async => jobs;
}

class _ZeroSlotJobRepository implements JobRepository {
  const _ZeroSlotJobRepository();

  @override
  Future<Job> getJob(String id) async => _zeroSlotJob;

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async => const [
    _zeroSlotJob,
  ];
}

const _zeroSlotJob = Job(
  id: 'zero-slot-job',
  type: '분류',
  day: '오늘',
  district: '광산구 하남동',
  title: '대기 신청 테스트 공고',
  time: '오후 6:00~10:00 · 4시간',
  pay: '54,000원',
  recruitCount: 4,
  remainingSlots: 0,
  filters: {JobFilter.all, JobFilter.available},
  place: '하남산단 6번로 12',
  task: '작은 소포를 번호별로 나누는 일이에요',
  qualifications: ['특별한 자격 조건이 없어요'],
);
