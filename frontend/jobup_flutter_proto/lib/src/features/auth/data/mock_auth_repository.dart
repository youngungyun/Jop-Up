import 'dart:convert';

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
    if (providerToken == 'mock-signup-provider-token') {
      return const AuthSignupRequired('mock-signup-token');
    }
    return AuthLoginSucceeded(
      AuthTokens(
        accessToken: _mockAccessToken(UserRole.worker),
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
    return AuthTokens(
      accessToken: _mockAccessToken(role),
      refreshToken: 'mock-refresh-token',
    );
  }

  @override
  Future<String> refresh({required String refreshToken}) async {
    return _mockAccessToken(UserRole.worker);
  }

  String _mockAccessToken(UserRole role) {
    String encode(Map<String, Object?> value) {
      return base64Url
          .encode(utf8.encode(jsonEncode(value)))
          .replaceAll('=', '');
    }

    final expiration =
        DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
        1000;
    return [
      encode({'alg': 'none', 'typ': 'JWT'}),
      encode({
        'sub': '1',
        'role': role == UserRole.worker ? 'WORKER' : 'EMPLOYER',
        'exp': expiration,
      }),
      'mock-signature',
    ].join('.');
  }
}
