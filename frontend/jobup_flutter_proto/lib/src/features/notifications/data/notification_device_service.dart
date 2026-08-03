import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/network/api_client.dart';

class NotificationDeviceService {
  NotificationDeviceService(this._apiClient, this._messaging);

  final ApiClient _apiClient;
  final FirebaseMessaging? _messaging;
  String? _lastKnownToken;

  Stream<String> get onTokenRefresh =>
      _messaging?.onTokenRefresh ?? const Stream<String>.empty();

  Stream<RemoteMessage> get onForegroundMessage => _messaging == null
      ? const Stream<RemoteMessage>.empty()
      : FirebaseMessaging.onMessage;

  Stream<RemoteMessage> get onMessageOpenedApp => _messaging == null
      ? const Stream<RemoteMessage>.empty()
      : FirebaseMessaging.onMessageOpenedApp;

  Future<RemoteMessage?> getInitialMessage() async {
    return _messaging?.getInitialMessage();
  }

  Future<bool> requestPermission() async {
    final messaging = _messaging;
    if (messaging == null) return false;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return _isAuthorized(settings.authorizationStatus);
  }

  Future<void> registerCurrentToken(int memberId) async {
    // [FE 연동 가이드]
    // 로그인 성공 및 로그인 세션 복원 직후 호출한다. Android 13 이상에서는
    // 알림 권한이 허용된 뒤에만 FCM 토큰을 발급받아 백엔드에 등록한다.
    // 알림 권한 요청 시점을 바꾸려면 NotificationRuntime의
    // requestPermissionAndRegister() 호출 위치만 조정하면 된다.
    final messaging = _messaging;
    if (messaging == null) return;
    final settings = await messaging.getNotificationSettings();
    if (!_isAuthorized(settings.authorizationStatus)) return;

    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return;
    await registerToken(memberId, token);
  }

  Future<void> registerToken(int memberId, String token) async {
    // [FE 연동 가이드]
    // 백엔드는 동일 토큰 재등록을 멱등하게 처리하고, 토큰이 다른 계정에
    // 연결되어 있으면 현재 JWT 회원에게 재할당한다. 따라서 앱 시작 및
    // onTokenRefresh 시점마다 안전하게 호출할 수 있다.
    if (token.isEmpty) return;
    await _apiClient.post(
      '/api/device-tokens',
      body: {'memberId': memberId, 'token': token},
    );
    _lastKnownToken = token;
  }

  Future<void> unregisterCurrentToken(int memberId) async {
    // [FE 연동 가이드]
    // 반드시 로컬 Access Token을 삭제하기 전에 호출해야 Authorization 헤더가
    // 유지된다. 로그아웃 순서는 auth_session.dart의 logout()에서 관리한다.
    final token = _lastKnownToken ?? await _messaging?.getToken();
    if (token == null || token.isEmpty) return;
    await _apiClient.delete(
      '/api/device-tokens',
      body: {'memberId': memberId, 'token': token},
    );
    _lastKnownToken = null;
  }

  bool _isAuthorized(AuthorizationStatus status) {
    return status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
  }
}
