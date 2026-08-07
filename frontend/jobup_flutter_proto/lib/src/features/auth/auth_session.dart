import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
import '../../core/network/api_client.dart';
import 'models/access_token_claims.dart';
import 'providers/auth_providers.dart';
import '../notifications/providers/notification_providers.dart';

enum AuthProvider { kakao, naver }

enum UserRole { worker, employer }

enum AuthStage {
  signedOut,
  loading,
  loginFailure,
  signUp,
  roleSelection,
  profileEntry,
  interestDistrictOnboarding,
  signedIn,
}

class AuthSession {
  const AuthSession({
    this.stage = AuthStage.signedOut,
    this.name,
    this.provider,
    this.role,
    this.memberId,
    this.signupToken,
    this.providerToken,
    this.isNewMember = false,
  });

  final AuthStage stage;
  final String? name;
  final AuthProvider? provider;
  final UserRole? role;
  final int? memberId;

  /// 미가입 사용자가 로그인으로 들어와 역할을 고르기 전까지 들고 있는 소셜 토큰.
  ///
  /// 역할이 정해져야 가입 검증([AuthRepository.verifySignup])을 부를 수 있어서다
  /// (signupToken이 역할을 담고, 가입 시 역할이 일치해야 한다). 저장하지 않고
  /// 가입 흐름 동안에만 메모리에 둔다.
  final String? providerToken;

  /// 이번 세션이 방금 마친 회원가입에서 온 것인지.
  ///
  /// 기존 회원의 로그인이나 복원된 세션과 구분해야 프로필 등록 안내를 신규
  /// 회원에게만 보여줄 수 있다.
  final bool isNewMember;

  /// 로그인 시도 결과 "가입 필요"로 응답받은 signupToken. 역할 선택 →
  /// 정보 입력을 거쳐 completeSignUp에 그대로 실어 보낸다.
  final String? signupToken;

  bool get isSignedIn => stage == AuthStage.signedIn;
}

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSession>(
      AuthSessionController.new,
      name: 'authSessionProvider',
    );

class AuthSessionController extends Notifier<AuthSession> {
  @override
  AuthSession build() {
    ref.watch(sessionInvalidationProvider);
    Future<void>.microtask(_restoreSession);
    return const AuthSession(stage: AuthStage.loading);
  }

  Future<void> _restoreSession() async {
    try {
      final storage = ref.read(authTokenStorageProvider);
      var accessToken = await storage.readAccessToken();
      final refreshToken = await storage.readRefreshToken();
      if (accessToken == null && refreshToken == null) {
        state = const AuthSession();
        return;
      }

      var claims = accessToken == null
          ? null
          : AccessTokenClaims.tryParse(accessToken);
      if (claims == null || claims.isExpired) {
        if (refreshToken == null || refreshToken.isEmpty) {
          await storage.clear();
          state = const AuthSession();
          return;
        }

        accessToken = await ref
            .read(authRepositoryProvider)
            .refresh(refreshToken: refreshToken);
        await storage.writeAccessToken(accessToken);
        claims = AccessTokenClaims.tryParse(accessToken);
      }

      if (claims == null || claims.isExpired) {
        await storage.clear();
        state = const AuthSession();
        return;
      }

      state = AuthSession(
        stage: AuthStage.signedIn,
        name: _defaultName(claims.role),
        role: claims.role,
        memberId: claims.memberId,
      );
    } catch (_) {
      await ref.read(authTokenStorageProvider).clear();
      state = const AuthSession();
    }
  }

  /// 소셜 SDK 로그인 후 카카오는 ID token, 네이버는 access token을
  /// 백엔드에 전달한다.
  Future<void> beginLogin(AuthProvider provider, UserRole role) async {
    var phase = 'social-login';
    String? providerToken;
    state = AuthSession(
      stage: AuthStage.loading,
      provider: provider,
      role: role,
    );
    try {
      providerToken = await ref
          .read(socialAuthRepositoryProvider)
          .login(provider);
      phase = 'backend-login';
      final repository = ref.read(authRepositoryProvider);
      final tokens = await repository.login(
        role: role,
        provider: provider,
        providerToken: providerToken,
      );
      phase = 'access-token-parse';
      final claims = AccessTokenClaims.tryParse(tokens.accessToken);
      if (claims == null) {
        throw const FormatException('백엔드 access token의 role을 확인할 수 없습니다.');
      }
      phase = 'session-token-storage';
      await ref
          .read(authTokenStorageProvider)
          .writeTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          );
      state = AuthSession(
        stage: AuthStage.signedIn,
        name: _defaultName(claims.role),
        provider: provider,
        role: claims.role,
        memberId: claims.memberId,
      );
      _debugAuth(
        'Login completed: provider=${provider.name}, role=${claims.role.name}',
      );
    } catch (error, stackTrace) {
      if (error is ApiException &&
          error.statusCode == 404 &&
          providerToken != null) {
        // 미가입 사용자다. 로그인 요청이 역할을 정해 주지 않으므로(소셜 토큰만
        // 보낸다), 여기서 자동으로 구직자로 가입시키지 않고 역할 선택 단계로
        // 보낸다. 역할이 정해진 뒤에야 그 역할로 가입 검증(verifySignup)을 한다
        // (signupToken이 역할을 담고, 가입 시 역할이 일치해야 하기 때문).
        state = AuthSession(
          stage: AuthStage.roleSelection,
          provider: provider,
          providerToken: providerToken,
        );
        _debugAuth(
          'Unregistered login → role selection: provider=${provider.name}',
        );
        return;
      }
      _debugAuthFailure(
        flow: 'login',
        phase: phase,
        provider: provider,
        role: role,
        error: error,
        stackTrace: stackTrace,
      );
      state = AuthSession(
        stage: AuthStage.loginFailure,
        provider: provider,
        role: role,
      );
    }
  }

  /// 백엔드가 심어 둔 개발용 계정으로 바로 로그인한다.
  ///
  /// 소셜 SDK 단계만 건너뛰고 토큰 저장·세션 확정은 [beginLogin]과 같은 길을
  /// 지나므로, 이 경로로 들어와도 이후 화면 동작은 실제 로그인과 다르지 않다.
  /// 미가입 분기(404 → 역할 선택)는 서버가 이미 계정을 심어 둔 상태라 없다.
  Future<void> beginDevLogin(UserRole role) async {
    var phase = 'dev-login';
    state = AuthSession(stage: AuthStage.loading, role: role);
    try {
      final tokens = await ref.read(authRepositoryProvider).devLogin(role: role);
      phase = 'access-token-parse';
      final claims = AccessTokenClaims.tryParse(tokens.accessToken);
      if (claims == null) {
        throw const FormatException('백엔드 access token의 role을 확인할 수 없습니다.');
      }
      phase = 'session-token-storage';
      await ref
          .read(authTokenStorageProvider)
          .writeTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          );
      state = AuthSession(
        stage: AuthStage.signedIn,
        name: _defaultName(claims.role),
        role: claims.role,
        memberId: claims.memberId,
      );
      _debugAuth('Dev login completed: role=${claims.role.name}');
    } catch (error, stackTrace) {
      _debugAuthFailure(
        flow: 'dev-login',
        phase: phase,
        role: role,
        error: error,
        stackTrace: stackTrace,
      );
      state = AuthSession(stage: AuthStage.loginFailure, role: role);
    }
  }

  void openSignUp() => state = const AuthSession(stage: AuthStage.signUp);

  Future<void> beginSignUp(AuthProvider provider, UserRole role) async {
    var phase = 'social-signup';
    state = AuthSession(
      stage: AuthStage.loading,
      provider: provider,
      role: role,
    );
    try {
      final providerToken = await ref
          .read(socialAuthRepositoryProvider)
          .login(provider, signupIntent: true);
      phase = 'backend-signup-verify';
      final signupToken = await ref
          .read(authRepositoryProvider)
          .verifySignup(
            role: role,
            provider: provider,
            providerToken: providerToken,
          );
      _debugAuth(
        'Signup verification completed: '
        'provider=${provider.name}, role=${role.name}',
      );
      state = AuthSession(
        stage: AuthStage.profileEntry,
        provider: provider,
        role: role,
        signupToken: signupToken,
      );
    } catch (error, stackTrace) {
      _debugAuthFailure(
        flow: 'signup-verify',
        phase: phase,
        provider: provider,
        role: role,
        error: error,
        stackTrace: stackTrace,
      );
      state = AuthSession(
        stage: AuthStage.loginFailure,
        provider: provider,
        role: role,
      );
    }
  }

  Future<void> selectRole(UserRole role) async {
    final provider = state.provider;
    if (provider == null) return;

    final providerToken = state.providerToken;
    // 로그인으로 들어온 미가입 흐름: 이제 역할이 정해졌으니 그 역할로 가입을
    // 검증해 signupToken을 받는다. 그래야 이어지는 정보 입력·가입에서 역할이
    // 어긋나지 않는다.
    if (providerToken != null) {
      state = AuthSession(
        stage: AuthStage.loading,
        provider: provider,
        role: role,
        providerToken: providerToken,
      );
      try {
        final signupToken = await ref
            .read(authRepositoryProvider)
            .verifySignup(
              role: role,
              provider: provider,
              providerToken: providerToken,
            );
        state = AuthSession(
          stage: AuthStage.profileEntry,
          provider: provider,
          role: role,
          signupToken: signupToken,
        );
        _debugAuth(
          'Role selected, signup verified: '
          'provider=${provider.name}, role=${role.name}',
        );
      } catch (error, stackTrace) {
        _debugAuthFailure(
          flow: 'role-selection-verify',
          phase: 'backend-signup-verify',
          provider: provider,
          role: role,
          error: error,
          stackTrace: stackTrace,
        );
        state = AuthSession(
          stage: AuthStage.loginFailure,
          provider: provider,
          role: role,
        );
      }
      return;
    }

    // 이미 가입 검증을 마친 경우(signupToken 보유): 그대로 정보 입력으로 간다.
    state = AuthSession(
      stage: AuthStage.profileEntry,
      provider: provider,
      role: role,
      signupToken: state.signupToken,
    );
  }

  Future<void> completeSignUp(String name) async {
    final provider = state.provider;
    final role = state.role;
    if (provider == null || role == null) return;

    state = AuthSession(
      stage: AuthStage.loading,
      provider: provider,
      role: role,
      signupToken: state.signupToken,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      final tokens = await repository.signup(
        signupToken: state.signupToken ?? '',
        role: role,
        name: name.trim(),
      );
      final claims = AccessTokenClaims.tryParse(tokens.accessToken);
      if (claims == null) {
        throw const FormatException('백엔드 access token의 회원 정보를 확인할 수 없습니다.');
      }
      await ref
          .read(authTokenStorageProvider)
          .writeTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          );
      state = AuthSession(
        stage: claims.role == UserRole.worker
            ? AuthStage.interestDistrictOnboarding
            : AuthStage.signedIn,
        name: name.trim(),
        provider: provider,
        role: claims.role,
        memberId: claims.memberId,
        isNewMember: true,
      );
    } catch (_) {
      state = AuthSession(stage: AuthStage.loginFailure, provider: provider);
    }
  }

  void backToLogin() => state = const AuthSession();

  void backToSignUp() => state = const AuthSession(stage: AuthStage.signUp);

  void completeInterestDistrictOnboarding() {
    if (state.stage != AuthStage.interestDistrictOnboarding ||
        state.role != UserRole.worker) {
      return;
    }
    state = AuthSession(
      stage: AuthStage.signedIn,
      name: state.name,
      provider: state.provider,
      role: state.role,
      memberId: state.memberId,
      isNewMember: state.isNewMember,
    );
  }

  Future<void> logout() async {
    final provider = state.provider;
    final memberId = state.memberId;
    final tokenStorage = ref.read(authTokenStorageProvider);
    String? refreshToken;
    try {
      refreshToken = await tokenStorage.readRefreshToken();
    } catch (_) {
      // 저장소 조회가 실패해도 앱의 로그아웃 상태 전환은 계속한다.
    }

    // [FE 연동 가이드]
    // 디바이스 토큰 해제 API에는 Authorization 헤더가 필요하므로 로컬 인증
    // 토큰을 삭제하기 전에 호출한다. 이 순서를 바꾸면 이전 사용자의 외부 알림이
    // 같은 기기에 계속 노출될 수 있다.
    if (memberId != null) {
      try {
        await ref
            .read(notificationDeviceServiceProvider)
            .unregisterCurrentToken(memberId);
      } catch (_) {
        // Logout must still complete even when the network is unavailable.
      }
    }
    ref.read(notificationRuntimeProvider).stop();

    try {
      await tokenStorage.clear();
    } catch (_) {
      // 저장소 삭제 실패가 서버·소셜 로그아웃 시도를 막지 않게 한다.
    } finally {
      state = const AuthSession();
    }

    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await ref
            .read(authRepositoryProvider)
            .logout(refreshToken: refreshToken);
      } catch (_) {
        // 서버 폐기 실패와 관계없이 이미 제거한 로컬 세션은 복원하지 않는다.
      }
    }

    final socialRepository = ref.read(socialAuthRepositoryProvider);
    if (provider != null) {
      try {
        await socialRepository.logout(provider);
      } catch (_) {
        // 소셜 SDK 로그아웃 실패와 관계없이 JobUp 세션은 반드시 제거한다.
      }
    } else {
      for (final socialProvider in AuthProvider.values) {
        try {
          await socialRepository.logout(socialProvider);
        } catch (_) {
          // 복원 세션은 제공자를 모르므로 두 SDK 로그아웃을 각각 최선으로 시도한다.
        }
      }
    }
  }

  void signOut() {
    unawaited(logout());
  }

  void _debugAuth(String message) {
    if (kDebugMode) {
      debugPrint('[Auth] $message');
    }
  }

  void _debugAuthFailure({
    required String flow,
    required String phase,
    // 개발용 로그인은 소셜 공급자를 거치지 않으므로 비어 있다.
    AuthProvider? provider,
    required UserRole role,
    required Object error,
    required StackTrace stackTrace,
  }) {
    if (!kDebugMode) return;
    final statusCode = error is ApiException ? error.statusCode : null;
    debugPrint(
      '[Auth] Flow failed: flow=$flow, phase=$phase, '
      'provider=${provider?.name ?? 'dev'}, role=${role.name}, '
      'statusCode=${statusCode ?? 'unavailable'}, '
      'errorType=${error.runtimeType}',
    );
    debugPrintStack(stackTrace: stackTrace);
  }

  String _defaultName(UserRole role) {
    return role == UserRole.worker ? '잡업 사용자' : '잡업 구인자';
  }
}
