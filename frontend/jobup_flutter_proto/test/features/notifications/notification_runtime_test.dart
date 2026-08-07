import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_providers.dart';
import 'package:jobup_flutter_proto/src/core/config/app_config.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/notifications/data/notification_device_service.dart';
import 'package:jobup_flutter_proto/src/features/notifications/data/notification_sse_client.dart';
import 'package:jobup_flutter_proto/src/features/notifications/providers/notification_providers.dart';

void main() {
  test('로컬에서도 Firebase 초기화에 성공하면 실제 알림 연동을 활성화한다', () {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(apiBaseUri: Uri.parse('https://example.test')),
        ),
        firebaseMessagingAvailableProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(notificationsEnabledProvider), isTrue);
  });

  test('FCM 토큰을 백엔드 기기 토큰 계약에 맞게 등록한다', () async {
    final apiClient = _RecordingApiClient();
    final service = NotificationDeviceService(apiClient, null);

    await service.registerToken(7, 'fcm-token');

    expect(apiClient.lastPath, '/api/device-tokens');
    expect(apiClient.lastBody, {'memberId': 7, 'token': 'fcm-token'});
  });

  test('최초 알림 목록 조회가 실패해도 실시간 수신을 시작한다', () async {
    final sseClient = _FakeSseClient();
    final runtime = NotificationRuntime(
      enabled: true,
      deviceService: NotificationDeviceService(_RecordingApiClient(), null),
      sseClient: sseClient,
      onRefresh: () async => throw StateError('일시적인 목록 조회 실패'),
      onNotification: (_) {},
      onQueueUpdate: (_) {},
      onNotificationOpened: () {},
    );
    addTearDown(runtime.dispose);

    await runtime.start(7);

    expect(sseClient.started, isTrue);
  });

  test('알림 런타임 종료 시 다른 계정에 SSE 기준값을 넘기지 않는다', () {
    final sseClient = _FakeSseClient();
    final runtime = NotificationRuntime(
      enabled: true,
      deviceService: NotificationDeviceService(_RecordingApiClient(), null),
      sseClient: sseClient,
      onRefresh: () async {},
      onNotification: (_) {},
      onQueueUpdate: (_) {},
      onNotificationOpened: () {},
    );

    runtime.stop();

    expect(sseClient.cursorReset, isTrue);
  });
}

class _FakeSseClient extends NotificationSseClient {
  _FakeSseClient()
    : super(
        baseUri: Uri.parse('https://example.test'),
        accessTokenProvider: () async => 'access-token',
      );

  bool started = false;
  bool cursorReset = false;

  @override
  void start(
    NotificationEventHandler onNotification, {
    QueueUpdateHandler? onQueueUpdate,
  }) {
    started = true;
  }

  @override
  void stop() {}

  @override
  void resetCursor() {
    cursorReset = true;
  }
}

class _RecordingApiClient implements ApiClient {
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    return const ApiResponse(statusCode: 201, data: null, headers: {});
  }

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) => throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
