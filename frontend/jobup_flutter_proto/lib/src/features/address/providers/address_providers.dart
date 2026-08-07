import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/address_repository.dart';
import '../data/http_address_repository.dart';

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => HttpAddressRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'addressRepositoryProvider',
);
