import '../models/district_option.dart';
import 'district_repository.dart';

class MockDistrictRepository implements DistrictRepository {
  const MockDistrictRepository();

  static const _districts = [
    DistrictOption(sigunguCode: '29110', sido: '광주광역시', sigungu: '동구'),
    DistrictOption(sigunguCode: '29140', sido: '광주광역시', sigungu: '서구'),
    DistrictOption(sigunguCode: '29155', sido: '광주광역시', sigungu: '남구'),
    DistrictOption(sigunguCode: '29170', sido: '광주광역시', sigungu: '북구'),
    DistrictOption(sigunguCode: '29200', sido: '광주광역시', sigungu: '광산구'),
  ];

  @override
  Future<List<DistrictOption>> search({required String keyword}) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];

    return _districts
        .where(
          (district) =>
              district.sido.contains(trimmed) ||
              district.sigungu.contains(trimmed) ||
              district.label.contains(trimmed),
        )
        .toList(growable: false);
  }
}
