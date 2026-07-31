import '../models/district_option.dart';

abstract interface class DistrictRepository {
  Future<List<DistrictOption>> search({required String keyword});
}
