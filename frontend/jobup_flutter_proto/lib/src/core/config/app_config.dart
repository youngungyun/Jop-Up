class AppConfig {
  const AppConfig({required this.apiBaseUri, this.kakaoNativeAppKey = ''});

  factory AppConfig.fromEnvironment() {
    return AppConfig(
      apiBaseUri: Uri.parse(
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://10.0.2.2:8080',
        ),
      ),
      kakaoNativeAppKey: const String.fromEnvironment('KAKAO_NATIVE_APP_KEY'),
    );
  }

  final Uri apiBaseUri;
  final String kakaoNativeAppKey;
}
