import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'src/app/job_up_app.dart';
import 'src/app/app_providers.dart';
import 'src/core/config/app_config.dart';
import 'src/features/auth/data/auth_token_storage.dart';
import 'src/features/auth/data/http_auth_repository.dart';
import 'src/features/auth/data/social_auth_repository.dart';
import 'src/features/auth/providers/auth_providers.dart';

export 'src/app/job_up_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.fromEnvironment();
  if (config.useMockAuth) {
    debugPrint('JobUp development mode: Mock authentication is enabled.');
  } else if (config.kakaoNativeAppKey.isNotEmpty) {
    await KakaoSdk.init(nativeAppKey: config.kakaoNativeAppKey);
  }
  runApp(
    ProviderScope(
      overrides: [
        if (!config.useMockAuth) ...[
          authTokenStorageProvider.overrideWith(
            (ref) => SecureAuthTokenStorage(),
          ),
          authRepositoryProvider.overrideWith(
            (ref) => HttpAuthRepository(
              apiClient: ref.watch(unauthenticatedApiClientProvider),
            ),
          ),
          socialAuthRepositoryProvider.overrideWith(
            (ref) => const KakaoNaverSocialAuthRepository(),
          ),
        ],
      ],
      child: const JobUpApp(),
    ),
  );
}
