import '../../../core/network/api_client.dart';
import '../models/profile.dart';
import 'profile_repository.dart';

/// 이름은 멤버 API에서 조회하고, 변경도 같은 API에 저장한다.
///
/// 세션의 표시 이름(`initialProfile`)은 조회 전 초기값이자, 서버가 빈 이름을
/// 준 경우의 폴백으로만 쓴다.
class HttpProfileRepository implements ProfileRepository {
  HttpProfileRepository({
    required this.apiClient,
    required Profile initialProfile,
  }) : _profile = initialProfile;

  final ApiClient apiClient;
  Profile _profile;

  @override
  Future<Profile> getProfile() async {
    final response = await apiClient.get('/api/member/me');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const FormatException('회원 정보 응답 형식이 올바르지 않습니다.');
    }
    final name = data['name'] as String? ?? '';
    if (name.isNotEmpty) {
      _profile = _profile.copyWith(name: name);
    }
    return _profile;
  }

  @override
  Future<void> updateBasicInfo({required String name}) async {
    await apiClient.put('/api/member/me', body: {'name': name});
    _profile = _profile.copyWith(name: name);
  }
}
