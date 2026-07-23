import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/app/app_frame.dart';
import 'package:jobup_flutter_proto/src/app/app_router.dart';
import 'package:jobup_flutter_proto/src/features/auth/login_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

class EmptyJobRepository implements JobRepository {
  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async {
    return [];
  }
}

class ErrorJobRepository implements JobRepository {
  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async {
    throw Exception('네트워크 오류');
  }
}

class DelayedJobRepository implements JobRepository {
  final Completer<List<Job>> completer = Completer();

  @override
  Future<List<Job>> getJobs({JobFilter filter = JobFilter.all}) async {
    return completer.future;
  }
}

void main() {
  Widget createTestApp(JobRepository repository) {
    return ProviderScope(
      overrides: [
        jobRepositoryProvider.overrideWithValue(repository),
      ],
      child: const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: AuthGate(),
      ),
    );
  }

  group('S15P11C205-84 Edge Cases & Error Handling Tests', () {
    testWidgets('1. 공고 목록 빈 화면 상태 UI 검증', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp(EmptyJobRepository()));

      // 로그인
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      // 빈 상태 안내 문구 확인 (스크롤 필요)
      await tester.drag(find.byType(AppFrame), const Offset(0, -300));
      await tester.pumpAndSettle();

      final emptyText = find.text('아직 등록된 공고가 없어요');
      expect(emptyText, findsOneWidget);
    });

    testWidgets('2. 네트워크 에러 및 재시도 로직 검증', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp(ErrorJobRepository()));

      // 로그인
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      // 에러 상태 안내 문구 확인 (스크롤 필요)
      await tester.drag(find.byType(AppFrame), const Offset(0, -500));
      await tester.pumpAndSettle();

      final errorText = find.text('일자리를 불러오지 못했어요.');
      expect(errorText, findsOneWidget);
      expect(find.text('다시 시도'), findsOneWidget);

      // 다시 시도 버튼 탭
      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();
      expect(errorText, findsOneWidget);
    });

    testWidgets('3. 데이터 로딩 중 상태 (ProgressIndicator) 검증', (WidgetTester tester) async {
      final delayedRepo = DelayedJobRepository();
      await tester.pumpWidget(createTestApp(delayedRepo));

      // 로그인
      await tester.tap(find.text('카카오로 로그인'));
      
      // 애니메이션 프레임 한 번 진행 (로딩 인디케이터 렌더링)
      await tester.pump();

      // 로딩 위젯 찾기 (스크롤 필요)
      await tester.drag(find.byType(AppFrame), const Offset(0, -300));
      await tester.pump();

      final loadingWidget = find.byType(CircularProgressIndicator);
      expect(loadingWidget, findsOneWidget);

      // 데이터 응답 완료 처리
      delayedRepo.completer.complete([]);
      await tester.pumpAndSettle();

      // 빈 화면 렌더링 확인
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('아직 등록된 공고가 없어요'), findsOneWidget);
    });
  });
}
