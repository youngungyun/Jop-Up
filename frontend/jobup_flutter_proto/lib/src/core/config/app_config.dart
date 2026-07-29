class AppConfig {
  const AppConfig({
    required this.apiBaseUri,
    this.kakaoNativeAppKey = '',
    this.useMockAuth = false,
    this.useMockInterestFeed = false,
  });

  factory AppConfig.fromEnvironment() {
    const isReleaseMode = bool.fromEnvironment('dart.vm.product');
    const mockAuthRequested = bool.fromEnvironment('USE_MOCK_AUTH');
    const mockInterestFeedRequested = bool.fromEnvironment(
      'USE_MOCK_INTEREST_FEED',
      defaultValue: mockAuthRequested,
    );
    return AppConfig(
      apiBaseUri: Uri.parse(
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://10.0.2.2:8080',
        ),
      ),
      kakaoNativeAppKey: const String.fromEnvironment('KAKAO_NATIVE_APP_KEY'),
      useMockAuth: mockAuthRequested && !isReleaseMode,
      useMockInterestFeed: mockInterestFeedRequested && !isReleaseMode,
    );
  }

  final Uri apiBaseUri;
  final String kakaoNativeAppKey;
  final bool useMockAuth;
  final bool useMockInterestFeed;
}
