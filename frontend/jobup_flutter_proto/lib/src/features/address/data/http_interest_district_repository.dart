import '../../../core/network/api_client.dart';
import '../models/district_option.dart';
import '../models/interest_district.dart';
import 'interest_district_repository.dart';

class HttpInterestDistrictRepository implements InterestDistrictRepository {
  const HttpInterestDistrictRepository({required this.apiClient});

  static const _basePath = '/api/interest-districts';

  final ApiClient apiClient;

  @override
  Future<List<InterestDistrict>> getInterestDistricts({
    required int memberId,
  }) async {
    final response = await apiClient.get(
      _basePath,
      query: {'memberId': memberId},
    );
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(InterestDistrict.fromJson)
        .toList(growable: false);
  }

  @override
  Future<InterestDistrict> addInterestDistrict({
    required int memberId,
    required DistrictOption district,
  }) async {
    final response = await apiClient.post(
      _basePath,
      body: {
        'memberId': memberId,
        'sigunguCode': district.sigunguCode,
        'sido': district.sido,
        'sigungu': district.sigungu,
      },
    );
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const ApiException(message: '등록한 관심 지역을 확인하지 못했어요.');
    }
    return InterestDistrict.fromJson(data);
  }

  @override
  Future<void> deleteInterestDistrict({required int id}) async {
    await apiClient.delete('$_basePath/$id');
  }
}
