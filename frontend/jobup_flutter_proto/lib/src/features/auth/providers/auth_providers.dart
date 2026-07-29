import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../data/mock_auth_repository.dart';

/// 카카오/네이버 SDK가 실제 토큰을 발급해 주기 전까지는 Mock을 기본으로
/// 쓴다. SDK 연동 시 HttpAuthRepository(apiClient: ref.watch(apiClientProvider))로
/// 교체하면 된다.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => const MockAuthRepository(),
  name: 'authRepositoryProvider',
);
