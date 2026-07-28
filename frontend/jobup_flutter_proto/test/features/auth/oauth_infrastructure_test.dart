import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/auth_token_storage.dart';

void main() {
  test('access token과 refresh token을 함께 저장하고 삭제한다', () async {
    final storage = MemoryAuthTokenStorage();

    await storage.writeTokens(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
    );

    expect(await storage.readAccessToken(), 'access-token');
    expect(await storage.readRefreshToken(), 'refresh-token');

    await storage.clear();

    expect(await storage.readAccessToken(), isNull);
    expect(await storage.readRefreshToken(), isNull);
  });

  test('동시 401 요청은 토큰을 한 번만 갱신하고 각각 한 번 재시도한다', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    var accessToken = 'expired-access-token';
    var refreshCount = 0;
    var successfulRequestCount = 0;
    final refreshStarted = Completer<void>();
    final releaseRefresh = Completer<void>();

    server.listen((request) async {
      final authorization = request.headers.value(
        HttpHeaders.authorizationHeader,
      );
      request.response.headers.contentType = ContentType.json;
      if (authorization == 'Bearer refreshed-access-token') {
        successfulRequestCount++;
        request.response.statusCode = HttpStatus.ok;
        request.response.write(jsonEncode({'ok': true}));
      } else {
        request.response.statusCode = HttpStatus.unauthorized;
        request.response.write(jsonEncode({'message': 'expired'}));
      }
      await request.response.close();
    });

    final client = HttpApiClient(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessTokenProvider: () async => accessToken,
      refreshAccessToken: () async {
        refreshCount++;
        if (!refreshStarted.isCompleted) {
          refreshStarted.complete();
        }
        await releaseRefresh.future;
        accessToken = 'refreshed-access-token';
        return accessToken;
      },
    );
    addTearDown(client.close);

    final firstRequest = client.get('/resource');
    await refreshStarted.future;

    final secondRequest = client.get('/resource');
    await Future<void>.delayed(Duration.zero);
    expect(refreshCount, 1);

    releaseRefresh.complete();
    final responses = await Future.wait([firstRequest, secondRequest]);

    expect(responses.every((response) => response.isSuccessful), isTrue);
    expect(refreshCount, 1);
    expect(successfulRequestCount, 2);
  });
}
