import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/mock_auth_repository.dart';
import '../data/social_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const MockAuthRepository(),
  name: 'authRepositoryProvider',
);

final socialAuthRepositoryProvider = Provider<SocialAuthRepository>(
  (ref) => const MockSocialAuthRepository(),
  name: 'socialAuthRepositoryProvider',
);
