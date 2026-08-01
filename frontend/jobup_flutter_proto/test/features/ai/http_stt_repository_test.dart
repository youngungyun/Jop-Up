import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/ai/data/http_stt_repository.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/recorded_audio.dart';

void main() {
  test('Spring STT 엔드포인트에 file multipart를 전송한다', () async {
    final apiClient = _SttApiClient();
    final repository = HttpSttRepository(apiClient: apiClient);

    final result = await repository.transcribe(
      RecordedAudio(
        bytes: Uint8List.fromList([1, 2, 3]),
        filename: 'voice.m4a',
        contentType: 'audio/mp4',
      ),
    );

    expect(apiClient.lastPath, '/api/ai/stt');
    final body = apiClient.lastBody! as MultipartRequestBody;
    expect(body.files, hasLength(1));
    expect(body.files.single.fieldName, 'file');
    expect(body.files.single.filename, 'voice.m4a');
    expect(body.files.single.contentType, 'audio/mp4');
    expect(body.files.single.bytes, [1, 2, 3]);
    expect(body.timeout, const Duration(seconds: 100));
    expect(result.language, 'ko');
    expect(result.text, '내일 포장 일');
  });

  test('빈 STT 문장은 오류로 처리한다', () async {
    final repository = HttpSttRepository(
      apiClient: _SttApiClient(responseText: '  '),
    );

    await expectLater(
      repository.transcribe(
        RecordedAudio(
          bytes: Uint8List.fromList([1]),
          filename: 'voice.m4a',
          contentType: 'audio/mp4',
        ),
      ),
      throwsA(isA<ApiException>()),
    );
  });
}

class _SttApiClient implements ApiClient {
  _SttApiClient({this.responseText = '내일 포장 일'});

  final String responseText;
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    return ApiResponse(
      statusCode: HttpStatus.ok,
      data: {'language': 'ko', 'text': responseText},
      headers: const {},
    );
  }

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) => throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
