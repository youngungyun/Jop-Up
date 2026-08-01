import '../../../core/network/api_client.dart';
import 'introduction_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 한 줄 소개 Repository.
///
/// 소개를 등록한 적이 없으면 서버가 introduction을 null로 내려주므로 빈
/// 문자열로 바꿔서 화면이 "아직 없음" 상태를 그대로 다루게 한다.
class HttpIntroductionRepository implements IntroductionRepository {
  const HttpIntroductionRepository({required this.apiClient});

  static const _path = '/api/profile/me/introduction';

  final ApiClient apiClient;

  @override
  Future<String> getIntroduction() async {
    final response = await apiClient.get(_path);
    final data = response.data;
    if (data is! Map<String, Object?>) return '';
    return data['introduction'] as String? ?? '';
  }

  @override
  Future<void> updateIntroduction(String introduction) async {
    await apiClient.patch(_path, body: {'introduction': introduction});
  }
}
