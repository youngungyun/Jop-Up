import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/common_widgets.dart';
import '../address/providers/interest_district_providers.dart';
import '../address/widgets/district_search_sheet.dart';

class InterestDistrictPage extends ConsumerStatefulWidget {
  const InterestDistrictPage({
    super.key,
    this.onboarding = false,
    this.onComplete,
  });

  final bool onboarding;
  final VoidCallback? onComplete;

  @override
  ConsumerState<InterestDistrictPage> createState() =>
      _InterestDistrictPageState();
}

class _InterestDistrictPageState extends ConsumerState<InterestDistrictPage> {
  String _successMessage = '관심 지역을 저장했어요.';

  Future<void> _openDistrictSearch(Set<String> registeredCodes) async {
    final selected = await showDistrictSearchSheet(
      context,
      registeredCodes: registeredCodes,
    );
    if (selected == null || selected.isEmpty || !mounted) return;

    _successMessage = selected.length == 1
        ? '${selected.single.label}를 추가했어요.'
        : '관심 지역 ${selected.length}곳을 추가했어요.';
    await ref.read(interestDistrictActionProvider.notifier).addAll(selected);
  }

  Future<void> _delete(int id, String label) async {
    _successMessage = '$label을 삭제했어요.';
    await ref.read(interestDistrictActionProvider.notifier).delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final districtsState = ref.watch(interestDistrictListProvider);
    final actionState = ref.watch(interestDistrictActionProvider);
    final isMutating = actionState.isLoading;

    ref.listen<AsyncValue<void>>(interestDistrictActionProvider, (
      previous,
      next,
    ) {
      if (previous?.isLoading == true && next.hasValue) {
        showAppSnackBar(context, _successMessage);
      }
    });

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.onboarding,
        title: Text(widget.onboarding ? '관심 지역 등록' : '관심 지역 관리'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(interestDistrictListProvider);
            await ref.read(interestDistrictListProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '일하고 싶은 지역',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text('등록한 행정구역의 모집 중 공고를 홈에서 한 번에 모아볼 수 있어요.'),
              const SizedBox(height: 20),
              districtsState.when(
                data: (districts) => districts.isEmpty
                    ? const _EmptyDistricts()
                    : Column(
                        children: [
                          for (final district in districts)
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.location_on_outlined),
                                title: Text(district.label),
                                subtitle: Text(district.sigunguCode),
                                trailing: IconButton(
                                  tooltip: '${district.label} 삭제',
                                  onPressed: isMutating
                                      ? null
                                      : () => _delete(
                                          district.id,
                                          district.label,
                                        ),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ),
                            ),
                        ],
                      ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, stackTrace) => _LoadError(
                  onRetry: () => ref.invalidate(interestDistrictListProvider),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                '관심 지역 추가',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: interestDistrictSearchButtonKey,
                onPressed: isMutating
                    ? null
                    : () => _openDistrictSearch(
                        districtsState.value
                                ?.map((district) => district.sigunguCode)
                                .toSet() ??
                            const <String>{},
                      ),
                icon: const Icon(Icons.search),
                label: const Text('지역 찾기'),
              ),
              const SizedBox(height: 8),
              const Text(
                '시·군·구 단위로 여러 지역을 한 번에 선택할 수 있어요.',
                textAlign: TextAlign.center,
              ),
              if (actionState.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '관심 지역을 변경하지 못했어요. 다시 시도해 주세요.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              if (widget.onboarding) ...[
                const SizedBox(height: 28),
                FilledButton(
                  onPressed:
                      districtsState.value?.isNotEmpty == true && !isMutating
                      ? widget.onComplete
                      : null,
                  child: const Text('관심 지역 등록 완료'),
                ),
                const SizedBox(height: 8),
                const Text(
                  '관심 지역을 한 곳 이상 등록하면 해당 지역의 공고를 확인할 수 있어요.',
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDistricts extends StatelessWidget {
  const _EmptyDistricts();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        children: [
          Icon(Icons.add_location_alt_outlined, size: 42),
          SizedBox(height: 10),
          Text(
            '아직 등록한 관심 지역이 없어요',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 4),
          Text('아래에서 시·군·구를 검색해 관심 지역을 등록해 보세요.'),
        ],
      ),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text('관심 지역을 불러오지 못했어요.'),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    ),
  );
}
