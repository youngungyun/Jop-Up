import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_session.dart';
import '../features/notifications/providers/notification_providers.dart';
import 'app_router.dart';

class JobUpApp extends ConsumerWidget {
  const JobUpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AuthSession>(authSessionProvider, (previous, next) {
      final runtime = ref.read(notificationRuntimeProvider);
      if (next.isSignedIn && next.memberId != null) {
        // [FE 연동 가이드]
        // 로그인 성공 또는 저장된 세션 복원 시 FCM 토큰 등록, 알림 목록 조회,
        // SSE 연결을 한 번에 시작한다. 인증 화면 흐름을 변경해도 signedIn 상태와
        // memberId만 정상 갱신하면 알림 런타임은 자동으로 시작된다.
        unawaited(runtime.start(next.memberId!));
      } else if (previous?.isSignedIn ?? false) {
        runtime.stop();
      }
    });
    return MaterialApp(
      title: '잡업 Job Up',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.home,
      onGenerateRoute: AppRouter.onGenerateRoute,
      // 글자 크기는 테마의 fontSize가 아니라 배율로 올린다. 화면 곳곳에 남아
      // 있는 고정 fontSize까지 함께 커져야 한 벌로 맞기 때문이다.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: AppSizing.minTextScale,
              maxScaleFactor: AppSizing.maxTextScale,
            ),
          ),
          child: child!,
        );
      },
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: blue, surface: paper),
        scaffoldBackgroundColor: paper,
        fontFamilyFallback: const ['Pretendard', 'Noto Sans KR'],
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: ink,
          ),
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          titleMedium: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: ink),
          bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: muted),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          height: AppSizing.navBarHeight,
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.all(AppSizing.tilePadding),
        ),
        chipTheme: const ChipThemeData(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          // 글자색을 비워 두면 기본값이 밝은 색이라 칩 배경과 겹쳐 글씨가
          // 보이지 않는다. 선택 여부와 관계없이 배경이 흰색·연한 파랑이므로
          // 두 경우 모두 진한 잉크색으로 고정한다.
          labelStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          secondaryLabelStyle: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizing.buttonHeight),
            textStyle: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSizing.buttonHeight),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }
}
