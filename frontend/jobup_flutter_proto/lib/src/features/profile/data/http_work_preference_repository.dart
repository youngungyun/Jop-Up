import '../../../core/network/api_client.dart';
import '../models/work_preference_option.dart';
import 'work_preference_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 근무 시간·조건 Repository.
///
/// 카탈로그(`/api/work-time`, `/api/work-condition`)는 사용자와 무관한 전역
/// 목록이고 서버가 sortOrder 오름차순으로 정렬해 주므로 여기서 다시 정렬하지 않는다.
class HttpWorkPreferenceRepository implements WorkPreferenceRepository {
  const HttpWorkPreferenceRepository({required this.apiClient});

  static const _workTimeIdKey = 'workTimeId';
  static const _workConditionIdKey = 'workConditionId';

  final ApiClient apiClient;

  @override
  Future<List<WorkPreferenceOption>> getWorkTimeCatalog() =>
      _getOptions('/api/work-time', idKey: _workTimeIdKey);

  @override
  Future<List<WorkPreferenceOption>> getMyWorkTimes() =>
      _getOptions('/api/profile/me/work-time', idKey: _workTimeIdKey);

  @override
  Future<void> saveWorkTimes(List<int> workTimeIds) async {
    await apiClient.put(
      '/api/profile/me/work-time',
      body: {'workTimeIds': workTimeIds},
    );
  }

  @override
  Future<List<WorkPreferenceOption>> getWorkConditionCatalog() =>
      _getOptions('/api/work-condition', idKey: _workConditionIdKey);

  @override
  Future<List<WorkPreferenceOption>> getMyWorkConditions() =>
      _getOptions('/api/profile/me/work-condition', idKey: _workConditionIdKey);

  @override
  Future<void> saveWorkConditions(List<int> workConditionIds) async {
    await apiClient.put(
      '/api/profile/me/work-condition',
      body: {'workConditionIds': workConditionIds},
    );
  }

  Future<List<WorkPreferenceOption>> _getOptions(
    String path, {
    required String idKey,
  }) async {
    final response = await apiClient.get(path);
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map((json) => WorkPreferenceOption.fromJson(json, idKey: idKey))
        .toList(growable: false);
  }
}
