import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/ai/data/http_ocr_repository.dart';
import 'package:jobup_flutter_proto/src/features/ai/models/picked_certificate_file.dart';

void main() {
  test('자격증 파일을 multipart로 보내고 인식된 이름을 파싱한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpOcrRepository(apiClient: apiClient);

    final result = await repository.recognize(
      const PickedCertificateFile(
        name: 'license.jpg',
        contentType: 'image/jpeg',
        bytes: [1, 2, 3],
      ),
    );

    expect(apiClient.lastPath, '/api/ai/ocr');
    final body = apiClient.lastBody as MultipartRequestBody;
    expect(body.files.single.fieldName, 'file');
    expect(body.files.single.filename, 'license.jpg');
    expect(result.certificateNames, ['운전면허']);
  });
}

class _RecordingApiClient implements ApiClient {
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    return const ApiResponse(
      statusCode: 200,
      data: {
        'certificateNames': ['운전면허'],
      },
      headers: {},
    );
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
