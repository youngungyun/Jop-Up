import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../features/auth/data/auth_token_storage.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
  name: 'appConfigProvider',
);

final authTokenStorageProvider = Provider<AuthTokenStorage>(
  (ref) => MemoryAuthTokenStorage(),
  name: 'authTokenStorageProvider',
);

final sessionInvalidationProvider =
    NotifierProvider<SessionInvalidationController, int>(
      SessionInvalidationController.new,
      name: 'sessionInvalidationProvider',
    );

class SessionInvalidationController extends Notifier<int> {
  @override
  int build() => 0;

  void notify() => state++;
}

final unauthenticatedApiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final client = HttpApiClient(
    baseUri: config.apiBaseUri,
    accessTokenProvider: () async => null,
  );
  ref.onDispose(client.close);
  return client;
}, name: 'unauthenticatedApiClientProvider');

final apiClientProvider = Provider<ApiClient>(
  (ref) => _authenticatedClient(ref),
  name: 'apiClientProvider',
);

/// AI 에이전트 전용 클라이언트.
///
/// `/api/ai/agent/*`는 LLM 호출이 끼어 있어 실측 2~4초, 느릴 때는 그 이상 걸린다
/// (Spring은 `ai.agent-read-timeout-seconds=180`까지 기다린다). 기본 10초로는
/// 서버가 아직 처리 중인데 클라이언트만 먼저 끊어버리므로 타임아웃만 늘려 쓴다.
final aiAgentApiClientProvider = Provider<ApiClient>(
  (ref) => _authenticatedClient(ref, timeout: const Duration(seconds: 60)),
  name: 'aiAgentApiClientProvider',
);

HttpApiClient _authenticatedClient(
  Ref ref, {
  Duration timeout = const Duration(seconds: 10),
}) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(authTokenStorageProvider);
  final unauthenticatedClient = ref.watch(unauthenticatedApiClientProvider);
  final client = HttpApiClient(
    timeout: timeout,
    baseUri: config.apiBaseUri,
    accessTokenProvider: config.useMockAuth
        ? () async => null
        : tokenStorage.readAccessToken,
    refreshAccessToken: config.useMockAuth
        ? null
        : () async {
            final refreshToken = await tokenStorage.readRefreshToken();
            if (refreshToken == null || refreshToken.isEmpty) return null;

            final response = await unauthenticatedClient.post(
              '/api/auth/refresh',
              body: {'refreshToken': refreshToken},
            );
            final data = response.data as Map<String, Object?>;
            final accessToken = data['accessToken'] as String;
            await tokenStorage.writeAccessToken(accessToken);
            return accessToken;
          },
    onAuthenticationFailed: config.useMockAuth
        ? null
        : () async {
            await tokenStorage.clear();
            ref.read(sessionInvalidationProvider.notifier).notify();
          },
  );
  ref.onDispose(client.close);
  return client;
}
