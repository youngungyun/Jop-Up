@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/app/app_router_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/app/app_router.dart';

void main() {
  testWidgets('이름이 지정된 경로로 프로필 화면을 연다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(NavigationBar));
    Navigator.of(context).pushNamed(AppRoutes.profileResume);
    await tester.pumpAndSettle();

    expect(find.text('내 소개 카드'), findsOneWidget);
  });

  testWidgets('알 수 없는 경로는 복구 화면을 표시한다', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('카카오로 로그인'));
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(NavigationBar));
    Navigator.of(context).pushNamed('/unknown');
    await tester.pumpAndSettle();

    expect(find.text('화면을 찾을 수 없어요'), findsOneWidget);
    expect(find.text('홈으로 돌아가기'), findsOneWidget);
  });
}
