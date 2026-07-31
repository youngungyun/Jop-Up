import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/profile_tutorial_step.dart';

/// 프로필 등록 안내의 진행 상태.
///
/// [step]이 null이면 안내가 떠 있지 않다는 뜻이다.
class ProfileTutorialState {
  const ProfileTutorialState({this.step, this.hasRun = false});

  final ProfileTutorialStep? step;

  /// 이번 세션에서 이미 한 번 띄웠는지.
  ///
  /// 토큰을 메모리에만 두어 앱을 다시 켜면 재로그인하므로, 세션 안에서만
  /// 기억해도 "최초 1회"가 지켜진다. 영구 저장은 로그인 유지가 붙는 시점에
  /// 함께 붙이면 된다.
  final bool hasRun;

  bool get isVisible => step != null;
}

final profileTutorialProvider =
    NotifierProvider<ProfileTutorialController, ProfileTutorialState>(
      ProfileTutorialController.new,
      name: 'profileTutorialProvider',
    );

class ProfileTutorialController extends Notifier<ProfileTutorialState> {
  @override
  ProfileTutorialState build() => const ProfileTutorialState();

  /// 신규 회원에게 안내를 시작한다. 이미 한 번 띄웠으면 아무 일도 하지 않는다.
  bool start() {
    if (state.hasRun) return false;
    state = const ProfileTutorialState(
      step: ProfileTutorialStep.interestDistrict,
      hasRun: true,
    );
    return true;
  }

  /// 다음 항목으로. 마지막이면 안내를 닫는다.
  void next() {
    final current = state.step;
    if (current == null) return;

    final nextIndex = current.index + 1;
    state = ProfileTutorialState(
      step: nextIndex < ProfileTutorialStep.values.length
          ? ProfileTutorialStep.values[nextIndex]
          : null,
      hasRun: true,
    );
  }

  void skip() => state = const ProfileTutorialState(hasRun: true);
}
