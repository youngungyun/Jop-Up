import '../models/address.dart';
import 'address_repository.dart';
import 'mock_addresses.dart';

class MockAddressRepository implements AddressRepository {
  const MockAddressRepository();

  @override
  Future<AddressSearchResult> search({
    required String keyword,
    int page = 1,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final trimmed = keyword.trim();
    final matched = trimmed.isEmpty
        ? const <AddressSuggestion>[]
        : mockAddresses
              .where(
                (address) =>
                    address.roadAddress.contains(trimmed) ||
                    address.jibunAddress.contains(trimmed),
              )
              .toList(growable: false);
    return AddressSearchResult(
      totalCount: matched.length,
      page: page,
      items: matched,
    );
  }
}
