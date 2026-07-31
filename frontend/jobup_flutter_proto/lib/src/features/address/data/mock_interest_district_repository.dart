import '../models/district_option.dart';
import '../models/interest_district.dart';
import 'interest_district_repository.dart';

/// 관심 지역 백엔드가 dev에 반영되기 전 개발 흐름을 위한 메모리 저장소.
///
/// [InterestDistrictRepository] 계약을 그대로 구현하므로 실제 API가 준비되면
/// Provider 설정만 바꾸고 화면과 상태 코드는 수정하지 않는다.
class MockInterestDistrictRepository implements InterestDistrictRepository {
  final _districtsByMember = <int, List<InterestDistrict>>{};
  var _nextId = 1;

  @override
  Future<List<InterestDistrict>> getInterestDistricts({
    required int memberId,
  }) async {
    return List.unmodifiable(_districtsByMember[memberId] ?? const []);
  }

  @override
  Future<InterestDistrict> addInterestDistrict({
    required int memberId,
    required DistrictOption district,
  }) async {
    final districts = _districtsByMember.putIfAbsent(memberId, () => []);
    for (final savedDistrict in districts) {
      if (savedDistrict.sigunguCode == district.sigunguCode) {
        return savedDistrict;
      }
    }

    final savedDistrict = InterestDistrict(
      id: _nextId++,
      sigunguCode: district.sigunguCode,
      sido: district.sido,
      sigungu: district.sigungu,
    );
    districts.add(savedDistrict);
    return savedDistrict;
  }

  @override
  Future<void> deleteInterestDistrict({required int id}) async {
    for (final districts in _districtsByMember.values) {
      districts.removeWhere((district) => district.id == id);
    }
  }
}
