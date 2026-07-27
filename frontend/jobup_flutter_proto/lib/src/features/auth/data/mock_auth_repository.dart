import '../auth_session.dart';
import '../models/auth_login_result.dart';
import '../models/auth_tokens.dart';
import 'auth_repository.dart';

/// 카카오/네이버 SDK 연동 전까지 사용하는 Mock 구현체.
/// 기존 화면 흐름을 그대로 유지하기 위해 로그인은 항상 즉시 성공하고,
/// 가입도 항상 즉시 성공한다.
class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  @override
  Future<AuthLoginResult> login({
    required AuthProvider provider,
    required String providerToken,
  }) async {
    return const AuthLoginSucceeded(
      AuthTokens(
        accessToken: 'mock-access-token',
        refreshToken: 'mock-refresh-token',
      ),
    );
  }

  @override
  Future<AuthTokens> signup({
    required String signupToken,
    required UserRole role,
    required String name,
    required String phone,
  }) async {
    return const AuthTokens(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
    );
  }
}
