import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_introduction_repository.dart';
import '../data/introduction_repository.dart';
import '../data/mock_introduction_repository.dart';

final introductionRepositoryProvider = Provider<IntroductionRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) {
    return MockIntroductionRepository();
  }
  return HttpIntroductionRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'introductionRepositoryProvider');

final introductionProvider =
    AsyncNotifierProvider<IntroductionController, String>(
      IntroductionController.new,
      name: 'introductionProvider',
    );

class IntroductionController extends AsyncNotifier<String> {
  @override
  Future<String> build() {
    final repository = ref.watch(introductionRepositoryProvider);
    return repository.getIntroduction();
  }
}

final introductionEditProvider =
    AsyncNotifierProvider.autoDispose<IntroductionEditController, void>(
      IntroductionEditController.new,
      name: 'introductionEditProvider',
    );

/// 저장 요청 전용 컨트롤러. 조회 상태(introductionProvider)와 분리해 두어,
/// 저장 실패로 화면 전체가 오류 화면으로 바뀌거나 입력값이 사라지지 않게 한다.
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
      final repository = ref.read(introductionRepositoryProvider);
      await repository.updateIntroduction(request);
      ref.invalidate(introductionProvider);
    });
  }
}
