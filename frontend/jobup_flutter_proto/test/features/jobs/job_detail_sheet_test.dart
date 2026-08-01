import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_jobs.dart';
import 'package:jobup_flutter_proto/src/features/jobs/job_application_flow.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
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
}

Widget _testApp(JobRepository repository) => ProviderScope(
  overrides: [jobRepositoryProvider.overrideWithValue(repository)],
  child: MaterialApp(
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
