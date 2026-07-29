abstract interface class AuthTokenStorage {
  Future<String?> readAccessToken();

  Future<void> writeAccessToken(String token);

  Future<void> clear();
}

/// 개발과 테스트에서 사용하는 메모리 저장소입니다.
/// 실제 로그인 연동에서는 보안 저장소 구현으로 교체해야 합니다.
class MemoryAuthTokenStorage implements AuthTokenStorage {
  String? _accessToken;

  @override
  Future<void> clear() async {
    _accessToken = null;
  }

  @override
  Future<String?> readAccessToken() async => _accessToken;

  @override
  Future<void> writeAccessToken(String token) async {
    _accessToken = token;
  }
}
