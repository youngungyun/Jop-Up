import '../auth_session.dart';
import '../models/auth_login_result.dart';
import '../models/auth_tokens.dart';

abstract interface class AuthRepository {
  Future<AuthLoginResult> login({
    required AuthProvider provider,
    required String providerToken,
  });

  Future<AuthTokens> signup({
    required String signupToken,
    required UserRole role,
    required String name,
    required String phone,
  });

  Future<String> refresh({required String refreshToken});
}
