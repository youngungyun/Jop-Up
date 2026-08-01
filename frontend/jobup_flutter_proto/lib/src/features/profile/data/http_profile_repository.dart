import '../../../core/network/api_client.dart';
import '../models/profile.dart';
import 'profile_repository.dart';

/// 이름 조회 API가 생기기 전까지 세션의 표시 이름을 초기값으로 사용하고,
/// 이름 변경은 실제 멤버 API에 저장한다.
class HttpProfileRepository implements ProfileRepository {
  HttpProfileRepository({
    required this.apiClient,
    required Profile initialProfile,
  }) : _profile = initialProfile;

  final ApiClient apiClient;
  Profile _profile;

  @override
  Future<Profile> getProfile() async => _profile;

  @override
  Future<void> updateBasicInfo({required String name}) async {
    await apiClient.put('/api/member/me', body: {'name': name});
    _profile = _profile.copyWith(name: name);
  }
}
