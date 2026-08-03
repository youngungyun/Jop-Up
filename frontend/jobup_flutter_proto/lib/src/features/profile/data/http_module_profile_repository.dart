import '../../../core/network/api_client.dart';
import '../models/module_profile.dart';
import 'module_profile_repository.dart';

class HttpModuleProfileRepository implements ModuleProfileRepository {
  const HttpModuleProfileRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<ModuleProfile> getMyProfile() async {
    final response = await apiClient.get('/api/profile/me');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const FormatException('프로필 응답 형식이 올바르지 않습니다.');
    }
    return ModuleProfile.fromJson(data);
  }
}
