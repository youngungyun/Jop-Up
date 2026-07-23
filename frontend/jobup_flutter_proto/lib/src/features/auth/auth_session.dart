import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthProvider { kakao, naver }

enum UserRole { worker, employer }

enum AuthStage { signedOut, loginFailure, signUp, roleSelection, profileEntry, signedIn }

class AuthSession {
  const AuthSession({
    this.stage = AuthStage.signedOut,
    this.name,
    this.provider,
    this.role,
  });

  final AuthStage stage;
  final String? name;
  final AuthProvider? provider;
  final UserRole? role;

  bool get isSignedIn => stage == AuthStage.signedIn;
}

final authSessionProvider =
    NotifierProvider<AuthSessionController, AuthSession>(
      AuthSessionController.new,
      name: 'authSessionProvider',
    );

class AuthSessionController extends Notifier<AuthSession> {
  @override
  AuthSession build() => const AuthSession();

  // 실제 구현에서는 OAuth 콜백의 providerUserId로 기존 가입자를 조회해
  // 역할을 서버가 판정합니다. 백엔드가 없는 동안은 로그인 화면에서 고른
  // 역할을 그대로 사용합니다.
  void beginLogin(AuthProvider provider, UserRole role) {
    state = AuthSession(
      stage: AuthStage.signedIn,
      name: role == UserRole.worker ? '잡업 사용자' : '잡업 구인자',
      provider: provider,
      role: role,
    );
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
    );
  }

  void completeSignUp(String name) {
    final provider = state.provider;
    final role = state.role;
    if (provider == null || role == null) return;
    state = AuthSession(
      stage: AuthStage.signedIn,
      name: name.trim(),
      provider: provider,
      role: role,
    );
  }

  void backToLogin() => state = const AuthSession();

  void backToRoleSelection() {
    final provider = state.provider;
    if (provider == null) {
      backToLogin();
      return;
    }
    state = AuthSession(stage: AuthStage.roleSelection, provider: provider);
  }

  void signOut() => state = const AuthSession();

  // 강제로 로그인 실패 상태를 만드는 Mock 메서드
  void simulateLoginFailure() {
    state = const AuthSession(stage: AuthStage.loginFailure);
  }
}
