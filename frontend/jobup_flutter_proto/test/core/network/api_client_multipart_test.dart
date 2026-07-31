import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';

void main() {
  test('multipart 본문과 인증 헤더를 전송한다', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    late String contentType;
    late String authorization;
    late List<int> requestBytes;

    server.listen((request) async {
      contentType = request.headers.contentType.toString();
      authorization =
          request.headers.value(HttpHeaders.authorizationHeader) ?? '';
      requestBytes = await request.fold<List<int>>(
        <int>[],
        (bytes, chunk) => bytes..addAll(chunk),
      );
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'ok': true}));
      await request.response.close();
    });

    final client = HttpApiClient(
      baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
      accessTokenProvider: () async => 'access-token',
    );
    addTearDown(client.close);

    await client.post(
      '/api/ai/stt',
      body: const MultipartRequestBody(
        files: [
          MultipartFilePart(
            fieldName: 'file',
            filename: 'voice.m4a',
            contentType: 'audio/mp4',
            bytes: [1, 2, 3],
          ),
        ],
      ),
    );

    final bodyText = latin1.decode(requestBytes);
    expect(contentType, contains('multipart/form-data'));
    expect(contentType, contains('boundary='));
    expect(authorization, 'Bearer access-token');
    expect(bodyText, contains('name="file"; filename="voice.m4a"'));
    expect(bodyText, contains('Content-Type: audio/mp4'));
  });
}
