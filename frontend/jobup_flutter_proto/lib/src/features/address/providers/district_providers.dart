import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/district_repository.dart';
import '../data/http_district_repository.dart';
import '../data/mock_district_repository.dart';

final districtRepositoryProvider = Provider<DistrictRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockInterestDistricts || config.useMockInterestFeed) {
    return const MockDistrictRepository();
  }
  return HttpDistrictRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'districtRepositoryProvider');
