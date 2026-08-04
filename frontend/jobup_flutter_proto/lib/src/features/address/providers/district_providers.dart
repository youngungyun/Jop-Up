import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/district_repository.dart';
import '../data/http_district_repository.dart';

final districtRepositoryProvider = Provider<DistrictRepository>(
  (ref) => HttpDistrictRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'districtRepositoryProvider',
);
