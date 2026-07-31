import '../../../core/network/api_client.dart';
import '../models/recorded_audio.dart';
import '../models/stt_result.dart';
import 'stt_repository.dart';

class HttpSttRepository implements SttRepository {
  const HttpSttRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<SttResult> transcribe(RecordedAudio audio) async {
    final response = await apiClient.post(
      '/api/ai/stt',
      body: MultipartRequestBody(
        timeout: const Duration(seconds: 100),
        files: [
          MultipartFilePart(
            fieldName: 'file',
            filename: audio.filename,
            contentType: audio.contentType,
            bytes: audio.bytes,
          ),
        ],
      ),
    );
    final data = response.data;
    if (data is! Map<String, Object?> ||
        data['language'] is! String ||
        data['text'] is! String) {
      throw const ApiException(message: '음성 인식 응답 형식이 올바르지 않습니다.');
    }

    final text = (data['text'] as String).trim();
    if (text.isEmpty) {
      throw const ApiException(message: '음성을 인식하지 못했습니다.');
    }
    return SttResult(language: data['language'] as String, text: text);
  }
}
