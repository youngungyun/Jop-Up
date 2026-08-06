import '../auth_session.dart';
import '../models/auth_tokens.dart';

abstract interface class AuthRepository {
  Future<AuthTokens> login({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  });

  Future<String> verifySignup({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  });

  Future<AuthTokens> signup({
    required String signupToken,
    required UserRole role,
    required String name,
  });

  /// 소셜 인증을 건너뛰고 백엔드가 심어 둔 개발용 계정으로 바로 토큰을 받는다
  /// (`POST /api/dev/login/{role}`). 카카오·네이버 SDK가 동작하지 않는 기기나
  /// 시연 준비 중에 쓴다. 디버그 빌드에서만 호출한다.
  Future<AuthTokens> devLogin({required UserRole role});

  Future<String> refresh({required String refreshToken});

  Future<void> logout({required String refreshToken});
}
