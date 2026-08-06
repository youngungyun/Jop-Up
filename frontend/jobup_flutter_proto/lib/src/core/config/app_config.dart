class AppConfig {
  const AppConfig({
    required this.apiBaseUri,
    this.kakaoNativeAppKey = '',
    this.useMockAuth = false,
    this.useMockInterestFeed = false,
    this.useMockInterestDistricts = false,
    this.useMockAttendance = false,
    this.useMockSurvey = false,
    this.demoJobSigunguCode = '',
    this.enableNotifications = false,
    this.enableDevLogin = false,
  });

  factory AppConfig.fromEnvironment() {
    const isReleaseMode = bool.fromEnvironment('dart.vm.product');
    const mockAuthRequested = bool.fromEnvironment('USE_MOCK_AUTH');
    const mockInterestFeedRequested = bool.fromEnvironment(
      'USE_MOCK_INTEREST_FEED',
      defaultValue: false,
    );
    const mockInterestDistrictsRequested = bool.fromEnvironment(
      'USE_MOCK_INTEREST_DISTRICTS',
      defaultValue: false,
    );
    const mockAttendanceRequested = bool.fromEnvironment(
      'USE_MOCK_ATTENDANCE',
      defaultValue: false,
    );
    const mockSurveyRequested = bool.fromEnvironment(
      'USE_MOCK_SURVEY',
      defaultValue: false,
    );
    const demoJobSigunguCode = String.fromEnvironment('DEMO_JOB_SIGUNGU_CODE');
    const notificationsRequested = bool.fromEnvironment(
      'ENABLE_NOTIFICATIONS',
      defaultValue: isReleaseMode,
    );
    // 개발용 바로 로그인. 디버그 빌드에서는 늘 켜 두고, 릴리스 빌드에서는
    // --dart-define=ENABLE_DEV_LOGIN=true 를 준 빌드에서만 켠다.
    const devLoginRequested = bool.fromEnvironment(
      'ENABLE_DEV_LOGIN',
      defaultValue: !isReleaseMode,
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
      useMockInterestDistricts:
          mockInterestDistrictsRequested && !isReleaseMode,
      useMockAttendance: mockAttendanceRequested && !isReleaseMode,
      useMockSurvey: mockSurveyRequested && !isReleaseMode,
      demoJobSigunguCode: demoJobSigunguCode,
      enableNotifications: notificationsRequested && !mockAuthRequested,
      enableDevLogin: devLoginRequested,
    );
  }

  final Uri apiBaseUri;
  final String kakaoNativeAppKey;
  final bool useMockAuth;
  final bool useMockInterestFeed;
  final bool useMockInterestDistricts;
  final bool useMockAttendance;
  final bool useMockSurvey;
  final String demoJobSigunguCode;
  final bool enableNotifications;
  final bool enableDevLogin;
}
