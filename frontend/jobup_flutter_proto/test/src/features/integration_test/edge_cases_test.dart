@Skip('목업 문구 결합 — CI 제외. 로컬: --run-skipped')
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/app/app_router.dart';
import 'package:jobup_flutter_proto/src/features/auth/login_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job_search_filters.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

class EmptyJobRepository implements JobRepository {
  @override
  Future<Job> getJob(String id) async => throw StateError('공고 없음');

  @override
  Future<List<Job>> getJobs({
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    return [];
  }
}

class ErrorJobRepository implements JobRepository {
  @override
  Future<Job> getJob(String id) async {
    throw Exception('네트워크 오류');
  }

  @override
  Future<List<Job>> getJobs({
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    throw Exception('네트워크 오류');
  }
}

class DelayedJobRepository implements JobRepository {
  final Completer<List<Job>> completer = Completer();

  @override
  Future<Job> getJob(String id) => Completer<Job>().future;

  @override
  Future<List<Job>> getJobs({
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    return completer.future;
  }
}

void main() {
  Widget createTestApp(JobRepository repository) {
    return ProviderScope(
      overrides: [jobRepositoryProvider.overrideWithValue(repository)],
      child: const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: AuthGate(),
      ),
    );
  }

  group('S15P11C205-84 Edge Cases & Error Handling Tests', () {
    testWidgets('1. 공고 목록 빈 화면 상태 UI 검증', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp(EmptyJobRepository()));
      await tester.pumpAndSettle();

      // 로그인 후 공고 목록 탭으로 이동(첫 탭은 "내 일정")
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('일자리 찾기').last);
      await tester.pumpAndSettle();

      final emptyText = find.text('아직 등록된 공고가 없어요');
      await tester.scrollUntilVisible(
        emptyText,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(emptyText, findsOneWidget);
    });

    testWidgets('2. 네트워크 에러 및 재시도 로직 검증', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp(ErrorJobRepository()));
      await tester.pumpAndSettle();

      // 로그인 후 공고 목록 탭으로 이동(첫 탭은 "내 일정")
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('일자리 찾기').last);
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).first, const Offset(0, -700));
      await tester.pumpAndSettle();
      final errorText = find.text('일자리를 불러오지 못했어요.');
      expect(errorText, findsOneWidget);
      final retryButton = find.text('다시 시도');
      expect(retryButton, findsOneWidget);

      // 다시 시도 버튼 탭
      await tester.ensureVisible(retryButton);
      await tester.pumpAndSettle();
      await tester.tap(retryButton);
      await tester.pumpAndSettle();
      expect(errorText, findsOneWidget);
    });

    testWidgets('3. 데이터 로딩 중 상태 (ProgressIndicator) 검증', (
      WidgetTester tester,
    ) async {
      final delayedRepo = DelayedJobRepository();
      await tester.pumpWidget(createTestApp(delayedRepo));
      await tester.pumpAndSettle();

      // 로그인 후 공고 목록 탭으로 이동(첫 탭은 "내 일정").
      // 목록 응답이 아직 오지 않은 상태라 pumpAndSettle은 쓸 수 없다.
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('일자리 찾기').last);
      await tester.pump(const Duration(milliseconds: 300));

      final loadingWidget = find.byType(CircularProgressIndicator);
      await tester.scrollUntilVisible(
        loadingWidget,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(loadingWidget, findsOneWidget);

      // 데이터 응답 완료 처리
      delayedRepo.completer.complete([]);
      await tester.pumpAndSettle();

      // 빈 화면 렌더링 확인
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.scrollUntilVisible(
        find.text('아직 등록된 공고가 없어요'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('아직 등록된 공고가 없어요'), findsOneWidget);
    });
  });
}
