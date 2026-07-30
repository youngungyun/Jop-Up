import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/auth/login_page.dart';

void main() {
  testWidgets('앱 실행 시 로그인 화면을 표시한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    expect(find.text('잡업 JobUp'), findsOneWidget);
    expect(find.text('카카오로 로그인'), findsOneWidget);
    expect(find.text('네이버로 로그인'), findsOneWidget);
  });

  testWidgets('Mock 인증은 OAuth 없이 구직자 홈으로 이동한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('로그아웃'), findsOneWidget);
    expect(find.text('일자리 찾기'), findsOneWidget);
  });

  testWidgets('회원가입 화면은 전화번호와 SMS 인증을 요구하지 않는다', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: JobSeekerSignUpPage())),
    );

    expect(find.textContaining('전화번호'), findsNothing);
    expect(find.textContaining('인증번호'), findsNothing);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: RecruiterSignUpPage())),
    );

    expect(find.textContaining('전화번호'), findsNothing);
    expect(find.textContaining('인증번호'), findsNothing);
  });
}
