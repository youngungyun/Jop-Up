import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
import 'models/access_token_claims.dart';
import 'models/auth_login_result.dart';
import 'providers/auth_providers.dart';

enum AuthProvider { kakao, naver }

enum UserRole { worker, employer }

enum AuthStage {
  signedOut,
  loading,
  loginFailure,
  signUp,
  roleSelection,
  profileEntry,
  signedIn,
}

class AuthSession {
  const AuthSession({
    this.stage = AuthStage.signedOut,
    this.name,
    this.provider,
    this.role,
    this.signupToken,
  });

  final AuthStage stage;
  final String? name;
  final AuthProvider? provider;
  final UserRole? role;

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
      );
    } catch (_) {
      await ref.read(authTokenStorageProvider).clear();
      state = const AuthSession();
    }
  }

  /// 소셜 SDK 로그인 후 카카오는 ID token, 네이버는 access token을
  /// 백엔드에 전달한다.
  Future<void> beginLogin(AuthProvider provider) {
    return _beginOAuth(provider);
  }

  Future<void> _beginOAuth(
    AuthProvider provider, {
    bool signupIntent = false,
  }) async {
    state = AuthSession(stage: AuthStage.loading, provider: provider);
    try {
      final providerToken = await ref
          .read(socialAuthRepositoryProvider)
          .login(provider, signupIntent: signupIntent);
      final repository = ref.read(authRepositoryProvider);
      final result = await repository.login(
        provider: provider,
        providerToken: providerToken,
      );
      switch (result) {
        case AuthLoginSucceeded(:final tokens):
          final claims = AccessTokenClaims.tryParse(tokens.accessToken);
          if (claims == null) {
            throw const FormatException('백엔드 access token의 role을 확인할 수 없습니다.');
          }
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
          );
        case AuthSignupRequired(:final signupToken):
          state = AuthSession(
            stage: AuthStage.roleSelection,
            provider: provider,
            signupToken: signupToken,
          );
      }
    } catch (_) {
      state = AuthSession(stage: AuthStage.loginFailure, provider: provider);
    }
  }

  void openSignUp() => state = const AuthSession(stage: AuthStage.signUp);

  Future<void> beginSignUp(AuthProvider provider) {
    return _beginOAuth(provider, signupIntent: true);
  }

  void selectRole(UserRole role) {
    final provider = state.provider;
    if (provider == null) return;
    state = AuthSession(
      stage: AuthStage.profileEntry,
      provider: provider,
      role: role,
      signupToken: state.signupToken,
    );
  }

  Future<void> completeSignUp(String name, String phone) async {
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
        phone: phone.trim(),
      );
      await ref
          .read(authTokenStorageProvider)
          .writeTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
          );
      state = AuthSession(
        stage: AuthStage.signedIn,
        name: name.trim(),
        provider: provider,
        role: role,
      );
    } catch (_) {
      state = AuthSession(stage: AuthStage.loginFailure, provider: provider);
    }
  }

  void backToLogin() => state = const AuthSession();

  void backToRoleSelection() {
    final provider = state.provider;
    if (provider == null) {
      backToLogin();
      return;
    }
    state = AuthSession(
      stage: AuthStage.roleSelection,
      provider: provider,
      signupToken: state.signupToken,
    );
  }

  Future<void> logout() async {
    final provider = state.provider;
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
    await ref.read(authTokenStorageProvider).clear();
    state = const AuthSession();
  }

  void signOut() {
    unawaited(logout());
  }

  // 강제로 로그인 실패 상태를 만드는 Mock 메서드
  void simulateLoginFailure() {
    state = const AuthSession(stage: AuthStage.loginFailure);
  }

  String _defaultName(UserRole role) {
    return role == UserRole.worker ? '잡업 사용자' : '잡업 구인자';
  }
}
