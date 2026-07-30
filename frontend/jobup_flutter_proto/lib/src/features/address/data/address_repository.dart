import '../models/address.dart';

abstract interface class AddressRepository {
  /// 백엔드가 상위 5건을 배열로 반환한다 (페이지네이션 없음).
  Future<List<AddressSuggestion>> search({required String keyword});
}
