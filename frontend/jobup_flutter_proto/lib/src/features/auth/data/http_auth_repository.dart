import '../../../core/network/api_client.dart';
import '../auth_session.dart';
import '../models/auth_tokens.dart';
import 'auth_repository.dart';

/// 백엔드 `/api/auth/*`를 호출하는 실제 구현체.
///
/// login에 넘기는 providerToken은 카카오/네이버 SDK가 발급한 진짜 access/id
/// 토큰이어야 서버 검증을 통과한다. 실제 앱 진입점에서 이 구현체를 주입하고,
/// 위젯 테스트에서는 MockAuthRepository를 기본으로 사용한다.
class HttpAuthRepository implements AuthRepository {
  const HttpAuthRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<AuthTokens> login({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  }) async {
    final response = await apiClient.post(
      '/api/auth/login',
      body: {
        'role': _roleName(role),
        'provider': _providerName(provider),
        'token': providerToken,
      },
    );
    final data = response.data as Map<String, Object?>;
    return _parseTokens(data['tokens']);
  }

  @override
  Future<String> verifySignup({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  }) async {
    final response = await apiClient.post(
      '/api/auth/signup/verify',
      body: {
        'role': _roleName(role),
        'provider': _providerName(provider),
        'token': providerToken,
      },
    );
    final data = response.data as Map<String, Object?>;
    return data['signupToken'] as String;
  }

  @override
  Future<AuthTokens> signup({
    required String signupToken,
    required UserRole role,
    required String name,
  }) async {
    final response = await apiClient.post(
      '/api/auth/signup',
      body: {'signupToken': signupToken, 'role': _roleName(role), 'name': name},
    );
    final data = response.data as Map<String, Object?>;
    return _parseTokens(data['tokens']);
  }

  @override
  Future<String> refresh({required String refreshToken}) async {
    final response = await apiClient.post(
      '/api/auth/refresh',
      body: {'refreshToken': refreshToken},
    );
    final data = response.data as Map<String, Object?>;
    return data['accessToken'] as String;
  }

  @override
  Future<void> logout({required String refreshToken}) async {
    await apiClient.post(
      '/api/auth/logout',
      body: {'refreshToken': refreshToken},
    );
  }

  AuthTokens _parseTokens(Object? tokens) {
    final map = tokens as Map<String, Object?>;
    return AuthTokens(
      accessToken: map['accessToken'] as String,
      refreshToken: map['refreshToken'] as String,
    );
  }

  String _providerName(AuthProvider provider) => switch (provider) {
    AuthProvider.kakao => 'KAKAO',
    AuthProvider.naver => 'NAVER',
  };

  String _roleName(UserRole role) => switch (role) {
    UserRole.worker => 'WORKER',
    UserRole.employer => 'EMPLOYER',
  };
}
