import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';

typedef NotificationEventHandler = void Function(AppNotification notification);

/// 대기열 변동 신호(queue-update) 수신 핸들러. 알림이 아니라 화면 갱신 트리거다.
typedef QueueUpdateHandler = void Function(int jobPostId);

class NotificationSseClient {
  NotificationSseClient({
    required this.baseUri,
    required this.accessTokenProvider,
  });

  final Uri baseUri;
  final Future<String?> Function() accessTokenProvider;

  HttpClient? _client;
  bool _running = false;
  int _generation = 0;
  int? _lastEventId;

  void start(
    NotificationEventHandler onNotification, {
    QueueUpdateHandler? onQueueUpdate,
  }) {
    // [FE 연동 가이드]
    // 일반 ApiClient는 응답 전체를 읽고 연결을 종료하므로 SSE에 재사용하지 않는다.
    // 이 전용 클라이언트는 로그인 동안 연결을 유지하고, 끊기면 최대 30초의
    // 지수 백오프로 재연결한다.
    stop();
    _running = true;
    final generation = _generation;
    unawaited(_connectLoop(generation, onNotification, onQueueUpdate));
  }

  void stop() {
    _running = false;
    _generation += 1;
    _client?.close(force: true);
    _client = null;
  }

  void resetCursor() {
    _lastEventId = null;
  }

  Future<void> _connectLoop(
    int generation,
    NotificationEventHandler onNotification,
    QueueUpdateHandler? onQueueUpdate,
  ) async {
    var retry = const Duration(seconds: 1);
    while (_isCurrent(generation)) {
      try {
        await _connectOnce(generation, onNotification, onQueueUpdate);
        retry = const Duration(seconds: 1);
      } catch (error) {
        if (_isCurrent(generation)) {
          debugPrint('Notification SSE disconnected: $error');
        }
      }
      if (!_isCurrent(generation)) return;
      await Future<void>.delayed(retry);
      if (!_isCurrent(generation)) return;
      final seconds = (retry.inSeconds * 2).clamp(1, 30);
      retry = Duration(seconds: seconds);
    }
  }

  Future<void> _connectOnce(
    int generation,
    NotificationEventHandler onNotification,
    QueueUpdateHandler? onQueueUpdate,
  ) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10)
      ..idleTimeout = const Duration(seconds: 45);
    _client = client;
    try {
      final uri = _resolve('/api/notifications/stream');
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'text/event-stream');
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final token = await accessTokenProvider();
      if (token == null || token.isEmpty) {
        throw StateError('SSE access token is unavailable.');
      }
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      if (_lastEventId != null) {
        // [FE 연동 가이드]
        // 마지막으로 처리한 notificationId를 보내면 서버가 연결 중 놓친 알림만
        // 다시 전송한다. 화면에서 중복을 제거할 때도 notificationId를 기준으로 한다.
        request.headers.set('Last-Event-ID', _lastEventId.toString());
      }

      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException(
          'SSE server returned ${response.statusCode}.',
          uri: uri,
        );
      }

      String? eventName;
      String? eventId;
      final dataLines = <String>[];
      await for (final line
          in response.transform(utf8.decoder).transform(const LineSplitter())) {
        if (!_isCurrent(generation)) return;
        if (line.isEmpty) {
          if (eventName == 'notification' && dataLines.isNotEmpty) {
            final json =
                jsonDecode(dataLines.join('\n')) as Map<String, Object?>;
            final notification = AppNotification.fromJson(json);
            _lastEventId = int.tryParse(eventId ?? '') ?? notification.id;
            onNotification(notification);
          } else if (eventName == 'queue-update' && dataLines.isNotEmpty) {
            // 휘발성 신호 — Last-Event-ID 커서를 움직이지 않는다 (복구 대상 아님).
            final json =
                jsonDecode(dataLines.join('\n')) as Map<String, Object?>;
            final jobPostId = (json['jobPostId'] as num?)?.toInt();
            if (jobPostId != null) onQueueUpdate?.call(jobPostId);
          }
          eventName = null;
          eventId = null;
          dataLines.clear();
        } else if (line.startsWith('event:')) {
          eventName = line.substring(6).trim();
        } else if (line.startsWith('id:')) {
          eventId = line.substring(3).trim();
        } else if (line.startsWith('data:')) {
          dataLines.add(line.substring(5).trimLeft());
        }
      }
    } finally {
      if (identical(_client, client)) {
        _client = null;
      }
      client.close(force: true);
    }
  }

  bool _isCurrent(int generation) => _running && generation == _generation;

  Uri _resolve(String path) {
    final normalizedBase = baseUri.toString().endsWith('/')
        ? baseUri
        : Uri.parse('${baseUri.toString()}/');
    return normalizedBase.resolve(
      path.startsWith('/') ? path.substring(1) : path,
    );
  }
}
