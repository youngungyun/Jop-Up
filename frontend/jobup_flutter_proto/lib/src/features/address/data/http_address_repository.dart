import '../../../core/network/api_client.dart';
import '../models/address.dart';
import 'address_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 주소 검색 Repository.
///
/// `GET /api/addresses?keyword={검색어}` — 상위 5건이 배열로 온다.
class HttpAddressRepository implements AddressRepository {
  const HttpAddressRepository({required this.apiClient});

  final ApiClient apiClient;

  static const _basePath = '/api/addresses';

  @override
  Future<List<AddressSuggestion>> search({required String keyword}) async {
    final response = await apiClient.get(
      _basePath,
      query: {'keyword': keyword},
    );
    final data = response.data;
    if (data is! List<Object?>) {
      return const [];
    }
    return data
        .whereType<Map<String, Object?>>()
        .map(AddressSuggestion.fromJson)
        .toList(growable: false);
  }
}
