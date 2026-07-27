import 'auth_tokens.dart';

/// 백엔드 `/api/auth/oauth/login`의 응답(AuthResult sealed interface)과 대응된다.
sealed class AuthLoginResult {
  const AuthLoginResult();
}

/// 이미 가입된 회원 — 바로 로그인 처리.
class AuthLoginSucceeded extends AuthLoginResult {
  const AuthLoginSucceeded(this.tokens);

  final AuthTokens tokens;
}

/// 가입 이력이 없는 계정 — signupToken을 들고 가입 흐름으로 이어간다.
class AuthSignupRequired extends AuthLoginResult {
  const AuthSignupRequired(this.signupToken);

  final String signupToken;
}
