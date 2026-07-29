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

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenStorage = ref.watch(authTokenStorageProvider);
  final client = HttpApiClient(
    baseUri: config.apiBaseUri,
    accessTokenProvider: tokenStorage.readAccessToken,
  );
  ref.onDispose(client.close);
  return client;
}, name: 'apiClientProvider');
