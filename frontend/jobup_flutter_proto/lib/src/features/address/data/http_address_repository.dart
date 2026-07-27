import '../../../core/network/api_client.dart';
import '../models/address.dart';
import 'address_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 주소 검색 Repository.
///
/// `GET /api/addresses?keyword={검색어}&page={페이지}`
class HttpAddressRepository implements AddressRepository {
  const HttpAddressRepository({required this.apiClient});

  final ApiClient apiClient;

  static const _basePath = '/api/addresses';

  @override
  Future<AddressSearchResult> search({
    required String keyword,
    int page = 1,
  }) async {
    final response = await apiClient.get(
      _basePath,
      query: {'keyword': keyword, 'page': page},
    );
    final data = response.data;
    if (data is! Map<String, Object?>) {
      return AddressSearchResult(totalCount: 0, page: page, items: const []);
    }
    return AddressSearchResult.fromJson(data);
  }
}
