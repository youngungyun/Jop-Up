import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/address_repository.dart';
import '../data/http_address_repository.dart';
import '../data/mock_address_repository.dart';

// 관심 지역 저장소와 같은 조건으로 Mock을 쓴다. 주소 검색만 실제 API를 타면
// 백엔드 없이 띄운 앱에서 관심 지역 등록을 끝낼 수 없어, 가입 직후 화면까지
// 손으로 확인할 수가 없다.
final addressRepositoryProvider = Provider<AddressRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockInterestDistricts || config.useMockInterestFeed) {
    return const MockAddressRepository();
  }
  return HttpAddressRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'addressRepositoryProvider');
