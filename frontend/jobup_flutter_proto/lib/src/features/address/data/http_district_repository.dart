import '../../../core/network/api_client.dart';
import '../models/district_option.dart';
import 'district_repository.dart';

class HttpDistrictRepository implements DistrictRepository {
  const HttpDistrictRepository({required this.apiClient});

  static const _basePath = '/api/districts';

  final ApiClient apiClient;

  @override
  Future<List<DistrictOption>> search({required String keyword}) async {
    final response = await apiClient.get(
      _basePath,
      query: {'keyword': keyword},
    );
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(DistrictOption.fromJson)
        .toList(growable: false);
  }
}
