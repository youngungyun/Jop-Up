import '../../../core/network/api_client.dart';
import '../auth_session.dart';
import '../models/auth_login_result.dart';
import '../models/auth_tokens.dart';
import 'auth_repository.dart';

/// 백엔드 `/api/auth/oauth/*`를 호출하는 실제 구현체.
///
/// login에 넘기는 providerToken은 카카오/네이버 SDK가 발급한 진짜 access/id
/// 토큰이어야 서버 검증을 통과한다. SDK 연동 전까지는 이 구현체를 직접 쓰지
/// 않고 MockAuthRepository를 기본으로 둔다(authProviders.dart 참고).
class HttpAuthRepository implements AuthRepository {
  const HttpAuthRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<AuthLoginResult> login({
    required AuthProvider provider,
    required String providerToken,
  }) async {
    final response = await apiClient.post(
      '/api/auth/oauth/login',
      body: {'provider': _providerName(provider), 'token': providerToken},
    );
    final data = response.data as Map<String, Object?>;
    if (data['isSigned'] == true) {
      return AuthLoginSucceeded(_parseTokens(data['tokens']));
    }
    return AuthSignupRequired(data['signupToken'] as String);
  }

  @override
  Future<AuthTokens> signup({
    required String signupToken,
    required UserRole role,
    required String name,
    required String phone,
  }) async {
    final response = await apiClient.post(
      '/api/auth/oauth/signup',
      body: {
        'signupToken': signupToken,
        'role': _roleName(role),
        'name': name,
        'phone': phone,
      },
    );
    final data = response.data as Map<String, Object?>;
    return _parseTokens(data['tokens']);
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
