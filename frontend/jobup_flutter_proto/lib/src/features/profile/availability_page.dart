import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/common_widgets.dart';
import 'models/work_preference_option.dart';
import 'providers/work_preference_providers.dart';

/// 근무 가능 시간대와 희망 근무 조건을 고르는 화면.
///
/// 선택지 문구는 서버 카탈로그(`/api/work-time`, `/api/work-condition`)를 그대로
/// 쓴다. 저장은 선택한 ID 목록으로 전체를 교체한다.
class AvailabilityPage extends ConsumerStatefulWidget {
  const AvailabilityPage({super.key});

  @override
  ConsumerState<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends ConsumerState<AvailabilityPage> {
  Future<void> _save() async {
    await ref.read(workPreferenceSaveProvider.notifier).save();
  }

  @override
  Widget build(BuildContext context) {
    final preferenceState = ref.watch(workPreferenceProvider);
    final saveState = ref.watch(workPreferenceSaveProvider);
    final isSaving = saveState.isLoading;

    ref.listen<AsyncValue<void>>(workPreferenceSaveProvider, (previous, next) {
      if (previous?.isLoading != true || !next.hasValue) return;
      if (!mounted) return;

      Navigator.pop(context);
      showAppSnackBar(context, '일할 수 있는 시간과 조건을 저장했어요.');
    });

    return Scaffold(
      appBar: AppBar(title: const Text('일할 수 있는 시간')),
      body: SafeArea(
        child: preferenceState.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              _LoadError(onRetry: () => ref.invalidate(workPreferenceProvider)),
          data: (preference) => preference.isEmptyCatalog
              ? const _EmptyCatalog()
              : _AvailabilityForm(
                  preference: preference,
                  isSaving: isSaving,
                  hasSaveError: saveState.hasError,
                  onToggleWorkTime: ref
                      .read(workPreferenceProvider.notifier)
                      .toggleWorkTime,
                  onToggleWorkCondition: ref
                      .read(workPreferenceProvider.notifier)
                      .toggleWorkCondition,
                  onSave: _save,
                ),
        ),
      ),
    );
  }
}

class _AvailabilityForm extends StatelessWidget {
  const _AvailabilityForm({
    required this.preference,
    required this.isSaving,
    required this.hasSaveError,
    required this.onToggleWorkTime,
    required this.onToggleWorkCondition,
    required this.onSave,
  });

  final WorkPreferenceState preference;
  final bool isSaving;
  final bool hasSaveError;
  final ValueChanged<int> onToggleWorkTime;
  final ValueChanged<int> onToggleWorkCondition;
  final Future<void> Function() onSave;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text('언제 일할 수 있으세요?', style: Theme.of(context).textTheme.titleLarge),
      const Text('해당하는 것을 모두 눌러 주세요'),
      const SizedBox(height: 10),
      _OptionChips(
        options: preference.workTimeCatalog,
        selectedIds: preference.selectedWorkTimeIds,
        isEnabled: !isSaving,
        onToggle: onToggleWorkTime,
      ),
      const SizedBox(height: 28),
      Text('이런 일은 어떠세요?', style: Theme.of(context).textTheme.titleLarge),
      const Text('괜찮은 것만 눌러 주세요'),
      const SizedBox(height: 10),
      _OptionChips(
        options: preference.workConditionCatalog,
        selectedIds: preference.selectedWorkConditionIds,
        isEnabled: !isSaving,
        onToggle: onToggleWorkCondition,
      ),
      const SizedBox(height: 28),
      FilledButton(
        onPressed: isSaving ? null : onSave,
        child: isSaving
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('저장하기'),
      ),
      const SizedBox(height: 8),
      const Text('하나도 고르지 않고 저장하면 전체 해제돼요.', textAlign: TextAlign.center),
      if (hasSaveError)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            '저장하지 못했어요. 다시 시도해 주세요.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
    ],
  );
}

class _OptionChips extends StatelessWidget {
  const _OptionChips({
    required this.options,
    required this.selectedIds,
    required this.isEnabled,
    required this.onToggle,
  });

  final List<WorkPreferenceOption> options;
  final Set<int> selectedIds;
  final bool isEnabled;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options)
        // 체크마크가 생기면 칩 폭이 늘어 Wrap이 다시 배치되고, 고를 때마다
        // 줄이 밀려 보인다. 선택 여부는 배경색으로만 알린다.
        FilterChip(
          label: Text(option.details),
          selected: selectedIds.contains(option.id),
          showCheckmark: false,
          onSelected: isEnabled ? (_) => onToggle(option.id) : null,
        ),
    ],
  );
}

class _EmptyCatalog extends StatelessWidget {
  const _EmptyCatalog();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(20),
      child: Text('선택할 수 있는 시간과 조건이 아직 없어요.', textAlign: TextAlign.center),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('시간과 조건을 불러오지 못했어요.', textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    ),
  );
}
