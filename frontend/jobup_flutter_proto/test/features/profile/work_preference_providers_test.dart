import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_work_preference_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/work_preference_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/models/work_preference_option.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/work_preference_providers.dart';

void main() {
  ProviderContainer createContainer(WorkPreferenceRepository repository) {
    final container = ProviderContainer(
      overrides: [
        workPreferenceRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    // autoDispose인 저장 컨트롤러가 read 사이에 폐기되지 않게 구독을 유지한다.
    container.listen(workPreferenceSaveProvider, (previous, next) {});
    return container;
  }

  test('초기 로드는 카탈로그와 이미 선택한 항목을 함께 읽는다', () async {
    final container = createContainer(
      _RecordingWorkPreferenceRepository(
        selectedWorkTimeIds: {2, 4},
        selectedWorkConditionIds: {1},
      ),
    );

    final state = await container.read(workPreferenceProvider.future);

    expect(state.workTimeCatalog, hasLength(12));
    expect(state.workConditionCatalog, hasLength(6));
    expect(state.selectedWorkTimeIds, {2, 4});
    expect(state.selectedWorkConditionIds, {1});
    expect(state.isEmptyCatalog, isFalse);
  });

  test('선택 토글은 서버를 호출하지 않고 로컬 상태만 바꾼다', () async {
    final repository = _RecordingWorkPreferenceRepository(
      selectedWorkTimeIds: {2},
    );
    final container = createContainer(repository);
    await container.read(workPreferenceProvider.future);

    final notifier = container.read(workPreferenceProvider.notifier);
    notifier.toggleWorkTime(3);
    notifier.toggleWorkTime(2);
    notifier.toggleWorkCondition(5);

    final state = container.read(workPreferenceProvider).value!;
    expect(state.selectedWorkTimeIds, {3});
    expect(state.selectedWorkConditionIds, {5});
    expect(repository.savedWorkTimeIds, isEmpty);
    expect(repository.savedWorkConditionIds, isEmpty);
  });

  test('저장은 선택한 ID를 보내고 서버 상태를 다시 읽는다', () async {
    final repository = _RecordingWorkPreferenceRepository();
    final container = createContainer(repository);
    await container.read(workPreferenceProvider.future);

    container.read(workPreferenceProvider.notifier)
      ..toggleWorkTime(2)
      ..toggleWorkCondition(3);
    await container.read(workPreferenceSaveProvider.notifier).save();

    expect(repository.savedWorkTimeIds, [
      [2],
    ]);
    expect(repository.savedWorkConditionIds, [
      [3],
    ]);
    expect(container.read(workPreferenceSaveProvider).hasError, isFalse);

    final reloaded = await container.read(workPreferenceProvider.future);
    expect(reloaded.selectedWorkTimeIds, {2});
    expect(reloaded.selectedWorkConditionIds, {3});
  });

  test('아무것도 고르지 않고 저장하면 빈 목록으로 전체 해제를 요청한다', () async {
    final repository = _RecordingWorkPreferenceRepository(
      selectedWorkTimeIds: {2},
      selectedWorkConditionIds: {3},
    );
    final container = createContainer(repository);
    await container.read(workPreferenceProvider.future);

    container.read(workPreferenceProvider.notifier)
      ..toggleWorkTime(2)
      ..toggleWorkCondition(3);
    await container.read(workPreferenceSaveProvider.notifier).save();

    expect(repository.savedWorkTimeIds, [<int>[]]);
    expect(repository.savedWorkConditionIds, [<int>[]]);

    final reloaded = await container.read(workPreferenceProvider.future);
    expect(reloaded.selectedWorkTimeIds, isEmpty);
    expect(reloaded.selectedWorkConditionIds, isEmpty);
  });

  test('저장 중 다시 저장을 눌러도 요청은 한 번만 나간다', () async {
    final repository = _RecordingWorkPreferenceRepository();
    final gate = Completer<void>();
    repository.saveGate = gate.future;
    final container = createContainer(repository);
    await container.read(workPreferenceProvider.future);
    container.read(workPreferenceProvider.notifier).toggleWorkTime(2);

    final controller = container.read(workPreferenceSaveProvider.notifier);
    final first = controller.save();
    final second = controller.save();
    gate.complete();
    await Future.wait([first, second]);

    expect(repository.savedWorkTimeIds, hasLength(1));
    expect(repository.savedWorkConditionIds, hasLength(1));
  });

  test('저장이 실패하면 선택은 유지되고 저장 상태에만 오류가 남는다', () async {
    final repository = _RecordingWorkPreferenceRepository(failOnSave: true);
    final container = createContainer(repository);
    await container.read(workPreferenceProvider.future);
    container.read(workPreferenceProvider.notifier).toggleWorkTime(2);

    await container.read(workPreferenceSaveProvider.notifier).save();

    expect(container.read(workPreferenceSaveProvider).hasError, isTrue);
    final state = container.read(workPreferenceProvider);
    expect(state.hasError, isFalse);
    expect(state.value!.selectedWorkTimeIds, {2});
  });

  test('카탈로그가 비어 있으면 빈 상태로 표시할 수 있다', () async {
    final container = createContainer(const _EmptyCatalogRepository());

    final state = await container.read(workPreferenceProvider.future);

    expect(state.isEmptyCatalog, isTrue);
  });
}

/// 저장 호출 인자와 횟수를 기록하는 Mock 래퍼. 카탈로그와 선택 상태 보관은
/// 실제 Mock Repository에 위임해 서버의 전체 교체 동작을 그대로 따른다.
class _RecordingWorkPreferenceRepository implements WorkPreferenceRepository {
  _RecordingWorkPreferenceRepository({
    Set<int>? selectedWorkTimeIds,
    Set<int>? selectedWorkConditionIds,
    this.failOnSave = false,
  }) : _delegate = MockWorkPreferenceRepository(
         selectedWorkTimeIds: selectedWorkTimeIds,
         selectedWorkConditionIds: selectedWorkConditionIds,
       );

  final MockWorkPreferenceRepository _delegate;
  final bool failOnSave;
  final List<List<int>> savedWorkTimeIds = [];
  final List<List<int>> savedWorkConditionIds = [];
  Future<void>? saveGate;

  @override
  Future<List<WorkPreferenceOption>> getWorkTimeCatalog() =>
      _delegate.getWorkTimeCatalog();

  @override
  Future<List<WorkPreferenceOption>> getWorkConditionCatalog() =>
      _delegate.getWorkConditionCatalog();

  @override
  Future<List<WorkPreferenceOption>> getMyWorkTimes() =>
      _delegate.getMyWorkTimes();

  @override
  Future<List<WorkPreferenceOption>> getMyWorkConditions() =>
      _delegate.getMyWorkConditions();

  @override
  Future<void> saveWorkTimes(List<int> workTimeIds) async {
    await saveGate;
    savedWorkTimeIds.add(List.of(workTimeIds));
    if (failOnSave) throw Exception('저장 실패');
    await _delegate.saveWorkTimes(workTimeIds);
  }

  @override
  Future<void> saveWorkConditions(List<int> workConditionIds) async {
    savedWorkConditionIds.add(List.of(workConditionIds));
    if (failOnSave) throw Exception('저장 실패');
    await _delegate.saveWorkConditions(workConditionIds);
  }
}

class _EmptyCatalogRepository implements WorkPreferenceRepository {
  const _EmptyCatalogRepository();

  @override
  Future<List<WorkPreferenceOption>> getWorkTimeCatalog() async => const [];

  @override
  Future<List<WorkPreferenceOption>> getWorkConditionCatalog() async =>
      const [];

  @override
  Future<List<WorkPreferenceOption>> getMyWorkTimes() async => const [];

  @override
  Future<List<WorkPreferenceOption>> getMyWorkConditions() async => const [];

  @override
  Future<void> saveWorkTimes(List<int> workTimeIds) async {}

  @override
  Future<void> saveWorkConditions(List<int> workConditionIds) async {}
}
