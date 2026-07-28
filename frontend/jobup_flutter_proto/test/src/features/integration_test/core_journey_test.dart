import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/app/app_frame.dart';
import 'package:jobup_flutter_proto/src/app/app_router.dart';
import 'package:jobup_flutter_proto/src/features/auth/login_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

void main() {
  Widget createTestApp() {
    return ProviderScope(
      overrides: [
        jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
      ],
      child: const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: AuthGate(),
      ),
    );
  }

  group('S15P11C205-84 Core Journey Tests', () {
    testWidgets('1. 신규 구직자 회원가입 흐름 (역할 선택 -> 프로필 입력 -> 완료)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 로그인 화면에서 '회원가입' 버튼 탭
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();

      // 회원가입 페이지에서 '카카오로 회원가입' 탭
      expect(find.text('카카오로 회원가입'), findsOneWidget);
      await tester.tap(find.text('카카오로 회원가입'));
      await tester.pumpAndSettle();

      // 역할 선택 페이지 (구직자 선택)
      expect(find.text('일을 구해요'), findsOneWidget);
      await tester.tap(find.text('일을 구해요'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('구직자로 계속하기'));
      await tester.pumpAndSettle();

      // 구직자 정보 입력 폼
      expect(find.text('구직자 정보 입력'), findsOneWidget);

      // 이름, 전화번호 입력
      await tester.enterText(find.byType(TextFormField).first, '문성준');
      await tester.enterText(find.byType(TextFormField).last, '01012345678');

      await tester.tap(find.text('가입 완료'));
      await tester.pumpAndSettle();

      // 완료 후 구직자 홈(AppFrame) 진입 확인
      expect(find.byType(AppFrame), findsOneWidget);
      expect(find.textContaining('좋은 일 찾아볼까요?'), findsOneWidget);
    });

    testWidgets('2. 공고 목록 조회 및 상세 화면 신청 흐름', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 카카오 로그인(바로 구직자로 로그인됨)
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      // 스크롤하여 공고 리스트가 나타나도록 함
      final jobCardFinder = find.text('하남동 물류센터 소포 분류');
      await tester.dragUntilVisible(
        jobCardFinder,
        find.byType(Scrollable).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      // 첫 번째 공고 카드 탭
      await tester.tap(jobCardFinder);
      await tester.pumpAndSettle();

      // 바텀시트(공고 상세) 열림 확인
      expect(find.text('이 일 신청하기'), findsOneWidget);

      // 신청하기 탭
      final applyButton = find.widgetWithText(FilledButton, '이 일 신청하기');
      await tester.ensureVisible(applyButton);
      await tester.pumpAndSettle();
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      // Navigator를 통해 신청 확인 화면으로 이동
      expect(find.text('이 일자리를 신청할까요?'), findsOneWidget);

      // 신청하기 탭
      await tester.tap(find.text('신청하기'));
      await tester.pumpAndSettle();

      // 성공 화면 확인
      expect(find.text('근무가 확정됐어요!'), findsOneWidget);

      // 홈으로 돌아가기 탭
      await tester.tap(find.text('홈으로 돌아가기'));
      await tester.pumpAndSettle();

      expect(find.byType(AppFrame), findsOneWidget);
    });

    testWidgets('3. AI 일자리 도우미 자연어 검색 흐름', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      // 말로 일자리 찾아보기 탭 (스크롤 필요할 수 있음)
      final voiceBtn = find.text('말로 일자리 찾아보기');
      await tester.dragUntilVisible(
        voiceBtn,
        find.byType(Scrollable).first,
        const Offset(0, -300),
      );
      await tester.tap(voiceBtn);
      await tester.pumpAndSettle();

      // AI 바텀시트 열림 확인
      expect(find.text('어떤 일을 찾으세요?'), findsOneWidget);

      // 제안 문구 탭 -> filter 변경 및 닫힘
      await tester.tap(find.text('제가 신청할 수 있는 일만 보여줘'));
      await tester.pumpAndSettle();

      // 바텀시트가 닫혔는지 확인
      expect(find.text('어떤 일을 찾으세요?'), findsNothing);
      expect(find.byType(AppFrame), findsOneWidget);
    });
  });
}
