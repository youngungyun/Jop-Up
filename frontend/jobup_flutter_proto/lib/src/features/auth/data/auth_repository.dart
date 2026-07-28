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

  Future<String> refresh({required String refreshToken});

  Future<void> logout({required String refreshToken});
}
