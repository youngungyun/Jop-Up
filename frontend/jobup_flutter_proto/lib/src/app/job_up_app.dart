import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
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
    // 강조색만 역할에 따라 갈린다. 나머지 테마 값은 두 역할이 공유한다.
    final role = ref.watch(
      authSessionProvider.select((session) => session.role),
    );
    final palette = role == UserRole.employer
        ? AppPalette.employer
        : AppPalette.worker;

    return MaterialApp(
      title: '잡업 Job Up',
      debugShowCheckedModeBanner: false,
      // 달력·시계 다이얼로그처럼 Flutter가 문구를 직접 그리는 위젯은 로케일을
      // 걸어 줘야 한국어로 나온다. 기기 언어와 무관하게 한국어로 고정한다 —
      // 화면 문구가 전부 한국어라 여기만 영어면 그 부분만 떠 보인다.
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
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
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: palette.accent,
              surface: palette.surface,
            ).copyWith(
              primary: palette.accent,
              onPrimary: Colors.white,
              primaryContainer: palette.accentTint,
              onPrimaryContainer: palette.onAccentTint,
            ),
        scaffoldBackgroundColor: palette.surface,
        fontFamilyFallback: const ['Pretendard', 'Noto Sans KR'],
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 29,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: ink,
          ),
          // 제목에도 행간을 준다. 한글 공고 제목은 두세 줄로 자주 넘어가는데,
          // height가 없으면 줄 사이가 붙어 본문(1.45~1.5)보다 되레 빽빽해 보인다.
          headlineMedium: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            height: 1.3,
            color: ink,
          ),
          titleLarge: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            height: 1.35,
            color: ink,
          ),
          titleMedium: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            height: 1.4,
            color: ink,
          ),
          bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: ink),
          bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: muted),
        ),
        // Material 3은 앱바 배경을 비워 두면 스크롤할 때 surfaceTint(강조색)를
        // 덧씌운다. 화면 위로 올리면 흰색, 내리면 강조색으로 물들어 헤더 색이
        // 오락가락한다. 파랑일 때는 티가 안 났지만 구인자 붉은색에서는 눈에
        // 띈다. 배경을 못 박고 틴트를 꺼서 어느 위치에서든 같게 둔다.
        //
        // dev의 `앱바스크롤틴트제거`(1d741a22)가 같은 문제를 고쳤다. 그쪽은
        // 배경을 paper로 고정했지만 여기서는 역할색을 깔아야 해서, 틴트를 끄는
        // 세 줄만 같게 두고 배경은 palette.accent로 유지한다.
        appBarTheme: AppBarThemeData(
          // 역할색을 면으로 깐다. 화면에 들어선 순간 어느 쪽인지 읽힌다.
          backgroundColor: palette.accent,
          foregroundColor: Colors.white,
          iconTheme: const IconThemeData(color: Colors.white),
          actionsIconTheme: const IconThemeData(color: Colors.white),
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
          elevation: 0,
          titleTextStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        // 흰 카드와 배경(paper)은 밝기 차이가 거의 없어서, 테두리가 없으면
        // 카드가 배경에 녹아 어디서 끊기는지 안 보인다. 그림자 대신 옅은 선으로
        // 경계를 준다.
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: line),
            borderRadius: BorderRadius.all(Radius.circular(18)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: AppSizing.navBarHeight,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          indicatorColor: palette.accentTint,
          elevation: 0,
          // 색을 비워 두면 Material 기본값이 배경과 비슷해 선택 여부를 읽기
          // 어렵다. 선택은 파랑, 나머지는 본문 회색으로 고정한다.
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: states.contains(WidgetState.selected)
                  ? palette.accent
                  : muted,
            ),
          ),
        ),
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.all(AppSizing.tilePadding),
        ),
        chipTheme: ChipThemeData(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          backgroundColor: Colors.white,
          selectedColor: palette.accentTint,
          // 글자색을 비워 두면 기본값이 밝은 색이라 칩 배경과 겹쳐 글씨가
          // 보이지 않는다. 선택 여부와 관계없이 배경이 흰색·연한 강조색이므로
          // 두 경우 모두 진한 잉크색으로 고정한다.
          labelStyle: const TextStyle(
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
            backgroundColor: palette.accent,
            foregroundColor: Colors.white,
            // Material 기본 비활성색(onSurface 38%/12%)은 대비가 2:1도 안 돼
            // 글씨가 흐려진다. '이미 신청한 공고예요'처럼 비활성 버튼이
            // 상태를 알리는 자리가 있어서 읽히는 색으로 고정한다.
            disabledBackgroundColor: disabledFill,
            disabledForegroundColor: muted,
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
            foregroundColor: ink,
            side: const BorderSide(color: line),
            disabledForegroundColor: muted,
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
