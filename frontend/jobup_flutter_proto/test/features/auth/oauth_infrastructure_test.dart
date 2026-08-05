import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_providers.dart';
import 'package:jobup_flutter_proto/src/core/config/app_config.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/auth/auth_session.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/auth_repository.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/auth_token_storage.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/http_auth_repository.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/mock_auth_repository.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/social_auth_repository.dart';
import 'package:jobup_flutter_proto/src/features/auth/models/access_token_claims.dart';
import 'package:jobup_flutter_proto/src/features/auth/models/auth_tokens.dart';
import 'package:jobup_flutter_proto/src/features/auth/providers/auth_providers.dart';

void main() {
  test('access token의 subject에서 memberId를 읽는다', () async {
    final tokens = await const MockAuthRepository().login(
      role: UserRole.worker,
      provider: AuthProvider.kakao,
      providerToken: 'provider-token',
    );

    final claims = AccessTokenClaims.tryParse(tokens.accessToken);

    expect(claims?.memberId, 1);
    expect(claims?.role, UserRole.worker);
  });

  test('로그인 요청은 provider와 token만 포함한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpAuthRepository(apiClient: apiClient);

    final tokens = await repository.login(
      role: UserRole.employer,
      provider: AuthProvider.kakao,
      providerToken: 'provider-token',
    );

    expect(apiClient.lastPath, '/api/auth/login');
    expect(apiClient.lastBody, {
      'provider': 'KAKAO',
      'token': 'provider-token',
    });
    expect(tokens.accessToken, 'access-token');
    expect(tokens.refreshToken, 'refresh-token');
  });

  test('미가입 사용자의 로그인 404는 역할 선택 단계로 보낸다(자동 가입 안 함)', () async {
    final repository = _MissingMemberAuthRepository();
    final container = ProviderContainer(
      overrides: [
        authTokenStorageProvider.overrideWithValue(MemoryAuthTokenStorage()),
        authRepositoryProvider.overrideWithValue(repository),
        socialAuthRepositoryProvider.overrideWithValue(
          _FixedSocialAuthRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(authSessionProvider);
    for (var attempt = 0; attempt < 10; attempt++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(authSessionProvider).stage == AuthStage.signedOut) {
        break;
      }
    }

    await container
        .read(authSessionProvider.notifier)
        .beginLogin(AuthProvider.kakao, UserRole.worker);

    // 역할을 아직 안 골랐으므로 역할 선택 단계에 머문다. verifySignup은 역할이
    // 정해진 뒤에 부르므로 이 시점에는 아직 호출되지 않는다.
    final afterLogin = container.read(authSessionProvider);
    expect(afterLogin.stage, AuthStage.roleSelection);
    expect(afterLogin.provider, AuthProvider.kakao);
    expect(repository.loginCalls, 1);
    expect(repository.verifySignupCalls, 0);

    // 구인자를 고르면 그 역할로 가입 검증 후 정보 입력 단계로 넘어간다.
    await container
        .read(authSessionProvider.notifier)
        .selectRole(UserRole.employer);

    final afterRole = container.read(authSessionProvider);
    expect(afterRole.stage, AuthStage.profileEntry);
    expect(afterRole.role, UserRole.employer);
    expect(afterRole.signupToken, 'signup-token');
    expect(repository.verifySignupCalls, 1);
    expect(repository.lastVerifyRole, UserRole.employer);
  });

  test('회원가입 검증 후 signup token을 반환한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpAuthRepository(apiClient: apiClient);

    final signupToken = await repository.verifySignup(
      role: UserRole.worker,
      provider: AuthProvider.kakao,
      providerToken: 'provider-token',
    );

    expect(apiClient.lastPath, '/api/auth/signup/verify');
    expect(apiClient.lastBody, {
      'role': 'WORKER',
      'provider': 'KAKAO',
      'token': 'provider-token',
    });
    expect(signupToken, 'signup-token');
  });

  test('추가 정보와 signup token으로 회원가입한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpAuthRepository(apiClient: apiClient);

    final tokens = await repository.signup(
      signupToken: 'signup-token',
      role: UserRole.worker,
      name: '잡업 사용자',
    );

    expect(apiClient.lastPath, '/api/auth/signup');
    expect(apiClient.lastBody, {
      'signupToken': 'signup-token',
      'role': 'WORKER',
      'name': '잡업 사용자',
    });
    expect(tokens.accessToken, 'access-token');
    expect(tokens.refreshToken, 'refresh-token');
  });

  test('로그아웃 요청으로 refresh token을 폐기한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpAuthRepository(apiClient: apiClient);

    await repository.logout(refreshToken: 'refresh-token');

    expect(apiClient.lastPath, '/api/auth/logout');
    expect(apiClient.lastBody, {'refreshToken': 'refresh-token'});
  });

  test('서버 로그아웃이 실패해도 로컬 세션을 삭제한다', () async {
    final storage = MemoryAuthTokenStorage();
    final mockRepository = const MockAuthRepository();
    final tokens = await mockRepository.login(
      role: UserRole.worker,
      provider: AuthProvider.kakao,
      providerToken: 'provider-token',
    );
    await storage.writeTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    final repository = _FailingLogoutAuthRepository();
    final socialRepository = _RecordingSocialAuthRepository();
    final container = ProviderContainer(
      overrides: [
        authTokenStorageProvider.overrideWithValue(storage),
        authRepositoryProvider.overrideWithValue(repository),
        socialAuthRepositoryProvider.overrideWithValue(socialRepository),
      ],
    );
    addTearDown(container.dispose);

    container.read(authSessionProvider);
    for (var attempt = 0; attempt < 10; attempt++) {
      await Future<void>.delayed(Duration.zero);
      if (container.read(authSessionProvider).isSignedIn) break;
    }
    expect(container.read(authSessionProvider).isSignedIn, isTrue);

    await container.read(authSessionProvider.notifier).logout();

    expect(repository.logoutCalls, 1);
    expect(repository.lastRefreshToken, tokens.refreshToken);
    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
    expect(container.read(authSessionProvider).stage, AuthStage.signedOut);
    expect(socialRepository.loggedOutProviders, AuthProvider.values);
  });

  test('Mock 인증 모드의 API 요청에는 가짜 access token을 넣지 않는다', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    String? authorization;
    server.listen((request) async {
      authorization = request.headers.value(HttpHeaders.authorizationHeader);
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'ok': true}));
      await request.response.close();
    });

    final storage = MemoryAuthTokenStorage();
    await storage.writeTokens(
      accessToken: 'mock-access-token',
      refreshToken: 'mock-refresh-token',
    );
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            apiBaseUri: Uri.parse('http://127.0.0.1:${server.port}'),
            useMockAuth: true,
          ),
        ),
        authTokenStorageProvider.overrideWithValue(storage),
      ],
    );
    addTearDown(container.dispose);

    final response = await container.read(apiClientProvider).get('/public');

    expect(response.isSuccessful, isTrue);
    expect(authorization, isNull);
  });

  test('access token과 refresh token을 함께 저장하고 삭제한다', () async {
    final storage = MemoryAuthTokenStorage();

    await storage.writeTokens(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    );

    expect(await storage.readAccessToken(), 'access-token');
    expect(await storage.readRefreshToken(), 'refresh-token');

    await storage.clear();

    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });

  test('동시 401 요청은 토큰을 한 번만 갱신하고 각각 한 번 재시도한다', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    var accessToken = 'expired-access-token';
    var refreshCount = 0;
    var successfulRequestCount = 0;
    final refreshStarted = Completer<void>();
    final releaseRefresh = Completer<void>();

    server.listen((request) async {
      final authorization = request.headers.value(
        HttpHeaders.authorizationHeader,
      );
      request.response.headers.contentType = ContentType.json;
      if (authorization == 'Bearer refreshed-access-token') {
        successfulRequestCount++;
        request.response.statusCode = HttpStatus.ok;
        request.response.write(jsonEncode({'ok': true}));
      } else {
        request.response.statusCode = HttpStatus.unauthorized;
        request.response.write(jsonEncode({'message': 'expired'}));
      }
      await request.response.close();
    });

    final client = HttpApiClient(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessTokenProvider: () async => accessToken,
      refreshAccessToken: () async {
        refreshCount++;
        if (!refreshStarted.isCompleted) {
          refreshStarted.complete();
        }
        await releaseRefresh.future;
        accessToken = 'refreshed-access-token';
        return accessToken;
      },
    );
    addTearDown(client.close);

    final firstRequest = client.get('/resource');
    await refreshStarted.future;

    final secondRequest = client.get('/resource');
    await Future<void>.delayed(Duration.zero);
    expect(refreshCount, 1);

    releaseRefresh.complete();
    final responses = await Future.wait([firstRequest, secondRequest]);

    expect(responses.every((response) => response.isSuccessful), isTrue);
    expect(refreshCount, 1);
    expect(successfulRequestCount, 2);
  });
}

class _RecordingApiClient implements ApiClient {
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    if (path == '/api/auth/logout') {
      return const ApiResponse(
        statusCode: HttpStatus.noContent,
        data: null,
        headers: {},
      );
    }
    if (path == '/api/auth/signup/verify') {
      return const ApiResponse(
        statusCode: HttpStatus.ok,
        data: {'signupToken': 'signup-token'},
        headers: {},
      );
    }
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: {
        'tokens': {
          'accessToken': 'access-token',
          'refreshToken': 'refresh-token',
        },
      },
      headers: {},
    );
  }

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) => throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}

class _FailingLogoutAuthRepository extends MockAuthRepository
    implements AuthRepository {
  int logoutCalls = 0;
  String? lastRefreshToken;

  @override
  Future<void> logout({required String refreshToken}) async {
    logoutCalls++;
    lastRefreshToken = refreshToken;
    throw const ApiException(message: 'logout failed');
  }
}

class _MissingMemberAuthRepository extends MockAuthRepository
    implements AuthRepository {
  int loginCalls = 0;
  int verifySignupCalls = 0;
  UserRole? lastVerifyRole;

  @override
  Future<AuthTokens> login({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  }) async {
    loginCalls++;
    throw const ApiException(message: '존재하지 않는 회원입니다.', statusCode: 404);
  }

  @override
  Future<String> verifySignup({
    required UserRole role,
    required AuthProvider provider,
    required String providerToken,
  }) async {
    verifySignupCalls++;
    lastVerifyRole = role;
    return 'signup-token';
  }
}

class _FixedSocialAuthRepository implements SocialAuthRepository {
  @override
  Future<String> login(
    AuthProvider provider, {
    bool signupIntent = false,
  }) async {
    return 'provider-token';
  }

  @override
  Future<void> logout(AuthProvider provider) async {}
}

class _RecordingSocialAuthRepository implements SocialAuthRepository {
  final loggedOutProviders = <AuthProvider>[];

  @override
  Future<String> login(AuthProvider provider, {bool signupIntent = false}) =>
      throw UnimplementedError();

  @override
  Future<void> logout(AuthProvider provider) async {
    loggedOutProviders.add(provider);
  }
}
