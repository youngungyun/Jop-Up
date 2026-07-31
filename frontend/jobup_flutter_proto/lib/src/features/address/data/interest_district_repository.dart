import '../models/district_option.dart';
import '../models/interest_district.dart';

abstract interface class InterestDistrictRepository {
  Future<List<InterestDistrict>> getInterestDistricts({required int memberId});

  Future<InterestDistrict> addInterestDistrict({
    required int memberId,
    required DistrictOption district,
  });

  Future<void> deleteInterestDistrict({required int id});
}
