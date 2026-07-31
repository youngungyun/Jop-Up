import '../../../core/network/api_client.dart';
import '../models/work_experience.dart';
import 'work_experience_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 업종 경력 Repository.
class HttpWorkExperienceRepository implements WorkExperienceRepository {
  const HttpWorkExperienceRepository({required this.apiClient});

  static const _path = '/api/profile/me/experience';

  final ApiClient apiClient;

  @override
  Future<List<WorkExperience>> getWorkExperiences() async {
    final response = await apiClient.get(_path);
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(WorkExperience.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> addWorkExperience({
    required String details,
    required int workMonth,
  }) async {
    await apiClient.post(
      _path,
      body: {'details': details, 'workMonth': workMonth},
    );
  }

  @override
  Future<void> removeWorkExperience(int id) async {
    await apiClient.delete('$_path/$id');
  }
}
