import '../models/address.dart';

/// 위젯 테스트·오프라인 개발용 더미 주소. 실제 API가 준비되면 그대로 유지해도
/// [HttpAddressRepository]가 이 파일을 참조하지 않으므로 문제 없다.
const mockAddresses = [
  AddressSuggestion(
    roadAddress: '광주광역시 광산구 하남산단6번로 100',
    jibunAddress: '광주광역시 광산구 하남동 1234',
    zipCode: '62218',
    bcode: '2920011000',
    sigunguCode: '29200',
    sido: '광주광역시',
    sigungu: '광산구',
  ),
  AddressSuggestion(
    roadAddress: '광주광역시 광산구 수완로 52번길 8',
    jibunAddress: '광주광역시 광산구 수완동 987',
    zipCode: '62247',
    bcode: '2920012100',
    sigunguCode: '29200',
    sido: '광주광역시',
    sigungu: '광산구',
  ),
  AddressSuggestion(
    roadAddress: '광주광역시 광산구 목련로 153번길 19',
    jibunAddress: '광주광역시 광산구 운남동 456',
    zipCode: '62260',
    bcode: '2920013400',
    sigunguCode: '29200',
    sido: '광주광역시',
    sigungu: '광산구',
  ),
];
