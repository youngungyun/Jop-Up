import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_profile_repository.dart';
import '../data/profile_repository.dart';
import '../models/profile.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => MockProfileRepository(),
  name: 'profileRepositoryProvider',
);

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
  ({String name, String phoneNumber})? _lastRequest;

  @override
  FutureOr<void> build() {}

  Future<void> submitBasicInfo({
    required String name,
    required String phoneNumber,
  }) async {
    _lastRequest = (name: name, phoneNumber: phoneNumber);
    await _run();
  }

  Future<void> retry() => _run();

  Future<void> _run() async {
    final request = _lastRequest;
    if (state.isLoading || request == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(profileRepositoryProvider);
      await repository.updateBasicInfo(
        name: request.name,
        phoneNumber: request.phoneNumber,
      );
      ref.invalidate(profileProvider);
    });
  }
}

final introductionEditProvider =
    AsyncNotifierProvider.autoDispose<IntroductionEditController, void>(
      IntroductionEditController.new,
      name: 'introductionEditProvider',
    );

/// 한 줄 소개 저장 요청 전용 컨트롤러. ProfileEditController와 같은 이유로
/// 조회 상태(profileProvider)와 분리해 둔다.
class IntroductionEditController extends AsyncNotifier<void> {
  String? _lastRequest;

  @override
  FutureOr<void> build() {}

  Future<void> submitIntroduction(String introduction) async {
    _lastRequest = introduction;
    await _run();
  }

  Future<void> retry() => _run();

  Future<void> _run() async {
    final request = _lastRequest;
    if (state.isLoading || request == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(profileRepositoryProvider);
      await repository.updateIntroduction(request);
      ref.invalidate(profileProvider);
    });
  }
}
