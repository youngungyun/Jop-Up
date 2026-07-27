import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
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

/// 카카오/네이버 SDK가 실제 로그인 토큰을 내려주기 전까지 채워두는 자리.
/// SDK 연동 시 로그인 버튼 핸들러가 실제 토큰을 받아 beginLogin에 넘기도록
/// 바꾸면 된다.
const _devPlaceholderProviderToken = 'dev-placeholder-token';

class AuthSessionController extends Notifier<AuthSession> {
  @override
  AuthSession build() => const AuthSession();

  /// 서버에 로그인을 시도한다. 이미 가입된 회원이면 바로 로그인 처리하고,
  /// 가입 이력이 없으면 서버가 내려준 signupToken을 들고 가입 흐름으로
  /// 넘어간다. 로그인 화면에서 고른 역할은 기존 회원의 실제 역할을 서버가
  /// 아직 응답에 담아주지 않아, 잠정적으로 그대로 사용한다.
  Future<void> beginLogin(AuthProvider provider, UserRole role) async {
    state = AuthSession(
      stage: AuthStage.loading,
      provider: provider,
      role: role,
    );
    try {
      final repository = ref.read(authRepositoryProvider);
      final result = await repository.login(
        provider: provider,
        providerToken: _devPlaceholderProviderToken,
      );
      switch (result) {
        case AuthLoginSucceeded(:final tokens):
          await ref
              .read(authTokenStorageProvider)
              .writeAccessToken(tokens.accessToken);
          state = AuthSession(
            stage: AuthStage.signedIn,
            name: role == UserRole.worker ? '잡업 사용자' : '잡업 구인자',
            provider: provider,
            role: role,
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

  void beginSignUp(AuthProvider provider) {
    state = AuthSession(stage: AuthStage.roleSelection, provider: provider);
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

  /// signupToken이 없는 채로(예: 로그인 시도 없이 바로 "회원가입" 버튼으로
  /// 들어온 경우) 호출되면 서버가 요청을 거부한다 — 실제 SDK 연동 전까지
  /// 남아있는 한계다.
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
          .writeAccessToken(tokens.accessToken);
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

  void signOut() => state = const AuthSession();

  // 강제로 로그인 실패 상태를 만드는 Mock 메서드
  void simulateLoginFailure() {
    state = const AuthSession(stage: AuthStage.loginFailure);
  }
}
