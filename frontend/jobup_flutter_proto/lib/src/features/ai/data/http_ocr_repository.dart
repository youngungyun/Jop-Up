import '../../../core/network/api_client.dart';
import '../models/ocr_result.dart';
import '../models/picked_certificate_file.dart';
import 'ocr_repository.dart';

class HttpOcrRepository implements OcrRepository {
  const HttpOcrRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<OcrResult> recognize(PickedCertificateFile file) async {
    final response = await apiClient.post(
      '/api/ai/ocr',
      body: MultipartRequestBody(
        timeout: const Duration(seconds: 100),
        files: [
          MultipartFilePart(
            fieldName: 'file',
            filename: file.name,
            contentType: file.contentType,
            bytes: file.bytes,
          ),
        ],
      ),
    );
    final data = response.data;
    if (data is! Map<String, Object?> || data['certificateNames'] is! List) {
      throw const ApiException(message: '자격증 인식 응답을 확인하지 못했습니다.');
    }
    return OcrResult(
      certificateNames: (data['certificateNames'] as List<Object?>)
          .whereType<String>()
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList(growable: false),
    );
  }
}
