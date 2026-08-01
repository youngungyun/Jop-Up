import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../data/http_profile_repository.dart';
import '../data/mock_profile_repository.dart';
import '../data/profile_repository.dart';
import '../models/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) return MockProfileRepository();

  final session = ref.watch(authSessionProvider);
  return HttpProfileRepository(
    apiClient: ref.watch(apiClientProvider),
    initialProfile: Profile(name: session.name ?? '', phoneNumber: ''),
  );
}, name: 'profileRepositoryProvider');

final profileProvider = AsyncNotifierProvider<ProfileController, Profile>(
  ProfileController.new,
  name: 'profileProvider',
);

class ProfileController extends AsyncNotifier<Profile> {
  @override
  Future<Profile> build() {
    final repository = ref.watch(profileRepositoryProvider);
    return repository.getProfile();
  }
}

final profileEditProvider =
    AsyncNotifierProvider.autoDispose<ProfileEditController, void>(
      ProfileEditController.new,
      name: 'profileEditProvider',
    );

/// 기본 정보(이름·연락처) 저장 요청 전용 컨트롤러.
/// 조회 상태(profileProvider)와 분리해 두어, 저장 실패로 조회 화면 전체가
/// 오류 화면으로 바뀌거나 입력값이 사라지지 않게 한다.
class ProfileEditController extends AsyncNotifier<void> {
  String? _lastRequestedName;

  @override
  FutureOr<void> build() {}

  Future<void> submitBasicInfo({required String name}) async {
    _lastRequestedName = name;
    await _run();
  }

  Future<void> retry() => _run();

  Future<void> _run() async {
    final name = _lastRequestedName;
    if (state.isLoading || name == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(profileRepositoryProvider);
      await repository.updateBasicInfo(name: name);
      ref.invalidate(profileProvider);
    });
  }
}
