import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_work_preference_repository.dart';
import '../data/mock_work_preference_repository.dart';
import '../data/work_preference_repository.dart';
import '../models/work_preference_option.dart';

final workPreferenceRepositoryProvider = Provider<WorkPreferenceRepository>((
  ref,
) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) {
    return MockWorkPreferenceRepository();
  }
  return HttpWorkPreferenceRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'workPreferenceRepositoryProvider');

/// 화면이 한 번에 필요한 네 가지(시간 카탈로그·조건 카탈로그·선택한 시간·선택한 조건)를
/// 한 상태로 묶는다. 로딩과 오류 표면을 하나로 두어 시니어 사용자가 화면에서
/// 여러 개의 로딩·재시도를 따로 마주하지 않게 한다.
class WorkPreferenceState {
  const WorkPreferenceState({
    required this.workTimeCatalog,
    required this.workConditionCatalog,
    required this.selectedWorkTimeIds,
    required this.selectedWorkConditionIds,
  });

  final List<WorkPreferenceOption> workTimeCatalog;
  final List<WorkPreferenceOption> workConditionCatalog;
  final Set<int> selectedWorkTimeIds;
  final Set<int> selectedWorkConditionIds;

  bool get isEmptyCatalog =>
      workTimeCatalog.isEmpty && workConditionCatalog.isEmpty;

  WorkPreferenceState copyWith({
    Set<int>? selectedWorkTimeIds,
    Set<int>? selectedWorkConditionIds,
  }) => WorkPreferenceState(
    workTimeCatalog: workTimeCatalog,
    workConditionCatalog: workConditionCatalog,
    selectedWorkTimeIds: selectedWorkTimeIds ?? this.selectedWorkTimeIds,
    selectedWorkConditionIds:
        selectedWorkConditionIds ?? this.selectedWorkConditionIds,
  );
}

final workPreferenceProvider =
    AsyncNotifierProvider<WorkPreferenceController, WorkPreferenceState>(
      WorkPreferenceController.new,
      name: 'workPreferenceProvider',
    );

class WorkPreferenceController extends AsyncNotifier<WorkPreferenceState> {
  @override
  Future<WorkPreferenceState> build() async {
    final repository = ref.watch(workPreferenceRepositoryProvider);
    final [
      workTimeCatalog,
      workConditionCatalog,
      selectedWorkTimes,
      selectedWorkConditions,
    ] = await Future.wait([
      repository.getWorkTimeCatalog(),
      repository.getWorkConditionCatalog(),
      repository.getMyWorkTimes(),
      repository.getMyWorkConditions(),
    ]);

    return WorkPreferenceState(
      workTimeCatalog: workTimeCatalog,
      workConditionCatalog: workConditionCatalog,
      selectedWorkTimeIds: _toIdSet(selectedWorkTimes),
      selectedWorkConditionIds: _toIdSet(selectedWorkConditions),
    );
  }

  /// 선택 토글은 서버를 호출하지 않는다. 저장 버튼을 눌러야 서버에 반영된다.
  void toggleWorkTime(int workTimeId) {
    final current = state.value;
    if (current == null) return;

    state = AsyncData(
      current.copyWith(
        selectedWorkTimeIds: _toggled(current.selectedWorkTimeIds, workTimeId),
      ),
    );
  }

  void toggleWorkCondition(int workConditionId) {
    final current = state.value;
    if (current == null) return;

    state = AsyncData(
      current.copyWith(
        selectedWorkConditionIds: _toggled(
          current.selectedWorkConditionIds,
          workConditionId,
        ),
      ),
    );
  }

  Set<int> _toggled(Set<int> ids, int id) {
    final next = {...ids};
    if (!next.remove(id)) next.add(id);
    return next;
  }

  Set<int> _toIdSet(List<WorkPreferenceOption> options) =>
      options.map((option) => option.id).toSet();
}

final workPreferenceSaveProvider =
    AsyncNotifierProvider.autoDispose<WorkPreferenceSaveController, void>(
      WorkPreferenceSaveController.new,
      name: 'workPreferenceSaveProvider',
    );

/// 저장 요청 전용 컨트롤러. 조회 상태(workPreferenceProvider)와 분리해 두어,
/// 저장 실패로 선택 화면 전체가 오류 화면으로 바뀌거나 선택이 사라지지 않게 한다.
class WorkPreferenceSaveController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> save() async {
    if (state.isLoading) return;

    final selection = ref.read(workPreferenceProvider).value;
    if (selection == null) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(workPreferenceRepositoryProvider);
      // 두 요청 모두 전달한 목록으로 전체를 교체하므로 재시도해도 결과가 같다.
      // 뒤 요청이 실패하면 앞 요청만 반영된 상태로 남지만, 재시도가 두 값을
      // 다시 보내 복구한다.
      await repository.saveWorkTimes(selection.selectedWorkTimeIds.toList());
      await repository.saveWorkConditions(
        selection.selectedWorkConditionIds.toList(),
      );
      // 서버는 카탈로그에 없는 ID를 조용히 무시하므로, 저장 후 실제 반영 결과를
      // 다시 읽어 화면이 서버 상태와 어긋나지 않게 한다.
      ref.invalidate(workPreferenceProvider);
      await ref.read(workPreferenceProvider.future);
    });
  }
}
