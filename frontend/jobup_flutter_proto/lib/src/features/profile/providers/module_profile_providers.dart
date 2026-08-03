import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_module_profile_repository.dart';
import '../data/module_profile_repository.dart';
import '../models/module_profile.dart';

final moduleProfileRepositoryProvider = Provider<ModuleProfileRepository>(
  (ref) => HttpModuleProfileRepository(apiClient: ref.watch(apiClientProvider)),
  name: 'moduleProfileRepositoryProvider',
);

final moduleProfileProvider = FutureProvider.autoDispose<ModuleProfile>(
  (ref) => ref.watch(moduleProfileRepositoryProvider).getMyProfile(),
  name: 'moduleProfileProvider',
);
