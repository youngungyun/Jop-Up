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

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(authTokenStorageProvider);
  final unauthenticatedClient = ref.watch(unauthenticatedApiClientProvider);
  final client = HttpApiClient(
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
}, name: 'apiClientProvider');
