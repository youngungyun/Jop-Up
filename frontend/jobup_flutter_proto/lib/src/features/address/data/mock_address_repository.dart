import '../models/address.dart';
import 'address_repository.dart';
import 'mock_addresses.dart';

class MockAddressRepository implements AddressRepository {
  const MockAddressRepository();

  @override
  Future<List<AddressSuggestion>> search({required String keyword}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) {
      return const [];
    }
    return mockAddresses
        .where(
          (address) =>
              address.roadAddress.contains(trimmed) ||
              address.jibunAddress.contains(trimmed),
        )
        .toList(growable: false);
  }
}
