import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

Future<void> signIn(WidgetTester tester) async {
  await tester.tap(find.text('카카오로 로그인'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('로그아웃 상태에서는 OAuth 로그인 화면이 표시된다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    expect(find.text('잡업 JobUp'), findsOneWidget);
    expect(find.text('카카오로 로그인'), findsOneWidget);
    expect(find.text('네이버로 로그인'), findsOneWidget);
    expect(find.text('회원가입'), findsOneWidget);
  });

  testWidgets('회원가입 후 구직자 역할과 필수 정보를 등록한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('카카오로 회원가입'), findsOneWidget);
    await tester.tap(find.text('카카오로 회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('어떻게 이용하시겠어요?'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('일을 구해요'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('구직자로 계속하기'));
    await tester.pumpAndSettle();
    expect(find.text('구직자 정보 입력'), findsOneWidget);
    await tester.tap(find.text('가입 완료'));
    await tester.pumpAndSettle();
    expect(find.text('이름을 입력해 주세요.'), findsOneWidget);
    expect(find.text('전화번호를 입력해 주세요.'), findsOneWidget);
    final nameDecorator = tester.widget<InputDecorator>(
      find.byType(InputDecorator).at(0),
    );
    final errorBorder =
        nameDecorator.decoration.errorBorder as OutlineInputBorder;
    expect(errorBorder.borderSide.color, const Color(0xFFBA1A1A));
    await tester.enterText(find.byType(TextFormField).at(1), '010123');
    await tester.pumpAndSettle();
    expect(find.text('전화번호 형식에 맞지 않습니다.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), '문성준');
    await tester.enterText(find.byType(TextFormField).at(1), '01012345678');
    await tester.tap(find.text('가입 완료'));
    await tester.pumpAndSettle();
    expect(find.text('홈'), findsOneWidget);
  });

  testWidgets('회원가입에서 구인자를 선택하면 구인자 정보 입력으로 이동한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('회원가입'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('네이버로 회원가입'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('사람을 구해요'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('구인자로 계속하기'));
    await tester.pumpAndSettle();
    expect(find.text('구인자 정보 입력'), findsOneWidget);
    expect(find.text('사업자 정보 (선택)'), findsOneWidget);
    await tester.tap(find.text('가입 완료'));
    await tester.pumpAndSettle();
    expect(find.text('성명을 입력해 주세요.'), findsOneWidget);
    expect(find.text('전화번호를 입력해 주세요.'), findsOneWidget);
    expect(find.text('전화번호 인증을 완료해 주세요.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '문성준');
    await tester.enterText(find.byType(TextFormField).at(1), '01012345678');
    await tester.tap(find.text('인증번호 전송'));
    await tester.pump();
    expect(find.textContaining('인증번호 (남은 시간 3:00)'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('recruiter-verification-code')),
      '123456',
    );
    await tester.tap(find.text('확인'));
    await tester.pump();
    expect(find.text('전화번호 인증이 완료되었습니다.'), findsOneWidget);
    await tester.tap(find.text('가입 완료'));
    await tester.pumpAndSettle();
    expect(find.text('구인자 홈'), findsOneWidget);
  });

  testWidgets('로그인 화면에서 구인자를 선택하면 구인자 홈으로 로그인된다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    // 기본값은 구직자이므로, 로그인 전에 구인자로 바꿔야 한다.
    await tester.tap(find.text('구인자로 로그인'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    expect(find.text('구인자 홈'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('로그인 화면의 기본 선택은 구직자이며, 그대로 로그인하면 구직자 홈으로 이동한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('네이버로 로그인'));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('구인자 홈'), findsNothing);
  });

  testWidgets('로그인 후 홈을 열고 로그아웃할 수 있다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await signIn(tester);
    expect(find.text('잡업'), findsOneWidget);
    await tester.tap(find.byTooltip('로그아웃'));
    await tester.pumpAndSettle();
    expect(find.text('카카오로 로그인'), findsOneWidget);
  });

  testWidgets('하단 내비게이션으로 일정 탭을 열 수 있다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.tap(find.text('내 일정'));
    await tester.pumpAndSettle();
    expect(find.text('예정된 일'), findsOneWidget);
  });

  testWidgets('홈 필터를 선택하면 해당 일자리만 표시된다', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
        ],
        child: const JobUpApp(),
      ),
    );
    await tester.pumpAndSettle();
    await signIn(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '오늘'));
    await tester.pumpAndSettle();
    expect(find.text('하남동 물류센터 소포 분류'), findsOneWidget);
  });
}
