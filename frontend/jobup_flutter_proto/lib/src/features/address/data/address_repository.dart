import '../models/address.dart';

abstract interface class AddressRepository {
  Future<AddressSearchResult> search({required String keyword, int page = 1});
}
