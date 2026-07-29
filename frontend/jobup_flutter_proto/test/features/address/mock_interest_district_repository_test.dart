import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/app/app_providers.dart';
import 'package:jobup_flutter_proto/src/core/config/app_config.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_interest_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/models/address.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/interest_district_providers.dart';

void main() {
  const address = AddressSuggestion(
    roadAddress: '광주광역시 광산구 하남산단6번로 100',
    jibunAddress: '광주광역시 광산구 하남동 1234',
    zipCode: '62224',
    bcode: '2920011000',
    sigunguCode: '29200',
    sido: '광주광역시',
    sigungu: '광산구',
  );

  test('같은 회원과 행정구역을 중복 등록하면 기존 항목을 반환한다', () async {
    final repository = MockInterestDistrictRepository();

    final first = await repository.addInterestDistrict(
      memberId: 1,
      address: address,
    );
    final duplicate = await repository.addInterestDistrict(
      memberId: 1,
      address: address,
    );

    expect(duplicate.id, first.id);
    expect(await repository.getInterestDistricts(memberId: 1), hasLength(1));
  });

  test('개발용 관심지역 목업 설정이면 메모리 저장소를 선택한다', () {
    final container = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(
          AppConfig(
            apiBaseUri: Uri.parse('http://10.0.2.2:8080'),
            useMockAuth: true,
            useMockInterestFeed: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    expect(
      container.read(interestDistrictRepositoryProvider),
      isA<MockInterestDistrictRepository>(),
    );
  });
}
