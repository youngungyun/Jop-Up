import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../address/models/district_option.dart';
import '../address/providers/district_providers.dart';
import '../profile/models/certificate.dart';
import '../profile/models/work_preference_option.dart';
import '../profile/providers/certificate_providers.dart';
import 'models/job_time_bucket.dart';
import 'providers/job_providers.dart';

/// 카테고리별 필터 키워드를 고르는 시트를 연다.
///
/// 홈 상단 '필터' 칩에서 부른다. 지역·자격증·근무 조건·근무 시간·날짜를 골라
/// '적용'을 누르면 그 조건들이 목록에 반영된다(지역은 앱에서, 나머지는 서버에서).
Future<void> showJobFilterSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // 상태바·카메라 영역 아래에서 시작하게 해 손잡이가 가려지지 않도록 한다.
      useSafeArea: true,
      // 손잡이는 시트 안에서 직접 그린다. 시트 전체를 끌어 내릴 수 있게
      // DraggableScrollableSheet를 쓴다(스크롤 영역 어디서든 아래로 끌면 닫힘).
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        // 크기는 최대치로 고정한다. 살짝 끌면 snap이 다시 최대치로 되돌리고,
        // 충분히 끌어 내려 최소치에 닿으면 시트를 닫는다(중간 크기에 안 멈춘다).
        initialChildSize: 0.95,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        snap: true,
        builder: (context, scrollController) =>
            _JobFilterSheet(scrollController: scrollController),
      ),
    );

class _JobFilterSheet extends ConsumerStatefulWidget {
  const _JobFilterSheet({required this.scrollController});

  /// DraggableScrollableSheet가 준 컨트롤러. 이 컨트롤러를 쓰는 스크롤을 아래로
  /// 끌면 시트가 함께 내려간다(손잡이뿐 아니라 본문 어디서든).
  final ScrollController scrollController;

  @override
  ConsumerState<_JobFilterSheet> createState() => _JobFilterSheetState();
}

class _JobFilterSheetState extends ConsumerState<_JobFilterSheet> {
  // 시트에서는 임시 선택만 만지고, '적용'을 눌러야 목록에 반영한다. 칩을 누를
  // 때마다 재조회하면 시트가 열린 채 목록이 계속 깜빡인다.
  late Map<String, String> _districts; // 시군구 코드 → 이름
  late Set<int> _certificationIds;
  late Set<int> _conditionIds;
  late Set<JobTimeBucket> _timeBuckets;
  late Set<DateTime> _dates;

  // 검색으로 추가하는 필터의 입력창. 하나 고르면 입력을 비워 다음을 바로 칠 수
  // 있게 한다. Autocomplete가 내부에서 만들어 주므로 참조만 붙잡아 둔다.
  TextEditingController? _districtSearchController;
  TextEditingController? _certSearchController;

  // 아래로 끌어 닫는 도중 pop이 여러 번 불리지 않게 막는 빗장.
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _districts = {...ref.read(selectedJobDistrictsProvider)};
    _certificationIds = {...ref.read(selectedJobCertificationIdsProvider)};
    _conditionIds = {...ref.read(selectedJobConditionIdsProvider)};
    _timeBuckets = {...ref.read(selectedJobTimeBucketsProvider)};
    _dates = {...ref.read(selectedJobDatesProvider)};
  }

  int get _total =>
      _districts.length +
      _certificationIds.length +
      _conditionIds.length +
      _timeBuckets.length +
      _dates.length;

  void _reset() {
    setState(() {
      _districts = {};
      _certificationIds = {};
      _conditionIds = {};
      _timeBuckets = {};
      _dates = {};
      _districtSearchController?.clear();
      _certSearchController?.clear();
    });
  }

  void _apply() {
    ref.read(selectedJobDistrictsProvider.notifier).setAll(_districts);
    ref
        .read(selectedJobCertificationIdsProvider.notifier)
        .setAll(_certificationIds);
    ref.read(selectedJobConditionIdsProvider.notifier).setAll(_conditionIds);
    ref.read(selectedJobTimeBucketsProvider.notifier).setAll(_timeBuckets);
    ref.read(selectedJobDatesProvider.notifier).setAll(_dates);
    Navigator.of(context).pop();
  }

  // 여러 날짜를 고를 수 있다. 고른 날은 아래에 칩으로 쌓인다.
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 180)),
      helpText: '근무 날짜 추가',
    );
    if (picked == null) return;
    setState(
      () => _dates = {
        ..._dates,
        DateTime(picked.year, picked.month, picked.day),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final certifications = ref.watch(certificateCatalogProvider);
    final conditions = ref.watch(jobConditionCatalogProvider);

    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (notification) {
        // 어느 부분에서든 아래로 충분히 내려 최소 크기에 닿으면 시트를 닫는다.
        if (!_dismissing &&
            notification.extent <= notification.minExtent + 0.001) {
          _dismissing = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.of(context).maybePop();
          });
        }
        return false;
      },
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        // 검색바 밖(빈 영역)을 누르면 포커스를 풀어 검색 드롭다운을 닫는다.
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: widget.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '필터',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '원하는 키워드를 골라 조건에 맞는 일자리만 볼 수 있어요.',
                        style: TextStyle(color: muted, height: 1.4),
                      ),
                      const SizedBox(height: 20),
                      // 검색으로 추가하는 필터를 맨 위에 둔다(지역 → 자격증).
                      _SectionTitle('지역'),
                      const SizedBox(height: 12),
                      _DistrictPicker(
                        onSearch: (keyword) => ref
                            .read(districtRepositoryProvider)
                            .search(keyword: keyword),
                        selected: _districts,
                        onFieldController: (controller) =>
                            _districtSearchController = controller,
                        onAdd: (code, label) => setState(() {
                          _districts = {..._districts, code: label};
                          _districtSearchController?.clear();
                        }),
                        onRemove: (code) => setState(
                          () => _districts = {..._districts}..remove(code),
                        ),
                      ),
                      const SizedBox(height: 22),
                      _SectionTitle('자격증'),
                      const SizedBox(height: 12),
                      _CertificationPicker(
                        state: certifications,
                        selectedIds: _certificationIds,
                        onFieldController: (controller) =>
                            _certSearchController = controller,
                        onAdd: (id) => setState(() {
                          _certificationIds.add(id);
                          _certSearchController?.clear();
                        }),
                        onRemove: (id) =>
                            setState(() => _certificationIds.remove(id)),
                        onRetry: () =>
                            ref.invalidate(certificateCatalogProvider),
                      ),
                      const SizedBox(height: 22),
                      _CategorySection<WorkPreferenceOption>(
                        title: '근무 조건',
                        state: conditions,
                        selectedIds: _conditionIds,
                        idOf: (option) => option.id,
                        labelOf: (option) => option.details,
                        onToggle: (id) => setState(() {
                          if (!_conditionIds.remove(id)) _conditionIds.add(id);
                        }),
                        onRetry: () =>
                            ref.invalidate(jobConditionCatalogProvider),
                      ),
                      const SizedBox(height: 22),
                      _SectionTitle('근무 시간'),
                      const SizedBox(height: 12),
                      // 여러 시간대를 켤 수 있다(하나라도 맞으면 노출).
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final bucket in JobTimeBucket.values)
                            _KeywordChip(
                              label: bucket.label,
                              selected: _timeBuckets.contains(bucket),
                              onTap: () => setState(() {
                                if (!_timeBuckets.remove(bucket)) {
                                  _timeBuckets.add(bucket);
                                }
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _SectionTitle('날짜'),
                      const SizedBox(height: 12),
                      // 여러 날짜를 더할 수 있다. 고른 날은 칩으로 쌓이고 X로 뺀다.
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final date in _dates.toList()..sort())
                            InputChip(
                              avatar: const Icon(
                                Icons.calendar_today,
                                size: 18,
                              ),
                              label: Text('${date.month}월 ${date.day}일'),
                              onDeleted: () => setState(
                                () => _dates = {..._dates}..remove(date),
                              ),
                              backgroundColor: blueSoft,
                              labelStyle: const TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w700,
                              ),
                              side: const BorderSide(color: blue),
                            ),
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('날짜 추가'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // 액션 버튼은 스크롤과 분리해 아래에 고정한다. 3버튼 내비게이션 바에
              // '초기화'·'전체 보기'가 가리지 않도록 시스템 영역만큼 아래 여백을 더한다.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  20 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _total == 0 ? null : _reset,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        child: const Text('초기화'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _apply,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        child: Text(_total == 0 ? '전체 보기' : '적용하기 ($_total)'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 지역을 검색해 고르는 위젯. 지역명을 입력하면 전국 시군구를 검색해 드롭다운으로
/// 보여주고, 고른 지역은 검색창 아래에 칩으로 쌓인다. 여러 지역을 더할 수 있다.
class _DistrictPicker extends StatelessWidget {
  const _DistrictPicker({
    required this.onSearch,
    required this.selected,
    required this.onFieldController,
    required this.onAdd,
    required this.onRemove,
  });

  final Future<List<DistrictOption>> Function(String keyword) onSearch;
  final Map<String, String> selected;
  final ValueChanged<TextEditingController> onFieldController;
  final void Function(String code, String label) onAdd;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SearchAddField<DistrictOption>(
        hintText: '지역 검색 (예: 광산구)',
        labelOf: (option) => option.label,
        onSelected: (option) => onAdd(option.sigunguCode, option.label),
        onController: onFieldController,
        onSearch: (keyword) async {
          if (keyword.trim().isEmpty) return const <DistrictOption>[];
          final results = await onSearch(keyword.trim());
          // 이미 고른 지역은 후보에서 뺀다.
          return results.where(
            (option) => !selected.containsKey(option.sigunguCode),
          );
        },
      ),
      if (selected.isNotEmpty) ...[
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in selected.entries)
              _SelectedChip(
                label: entry.value,
                onRemove: () => onRemove(entry.key),
              ),
          ],
        ),
      ],
    ],
  );
}

/// 자격증을 검색해 고르는 위젯. 검색창에 이름을 치면 드롭다운으로 후보가 뜨고,
/// 고른 자격증은 검색창 아래에 칩으로 하나씩 쌓인다.
class _CertificationPicker extends StatelessWidget {
  const _CertificationPicker({
    required this.state,
    required this.selectedIds,
    required this.onFieldController,
    required this.onAdd,
    required this.onRemove,
    required this.onRetry,
  });

  final AsyncValue<List<CertificateCatalogItem>> state;
  final Set<int> selectedIds;
  final ValueChanged<TextEditingController> onFieldController;
  final ValueChanged<int> onAdd;
  final ValueChanged<int> onRemove;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => state.when(
    data: (catalog) {
      final available = catalog
          .where((item) => !selectedIds.contains(item.id))
          .toList(growable: false);
      final selected = catalog
          .where((item) => selectedIds.contains(item.id))
          .toList(growable: false);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SearchAddField<CertificateCatalogItem>(
            hintText: '자격증 검색',
            options: available,
            labelOf: (item) => item.name,
            onSelected: (item) => onAdd(item.id),
            onController: onFieldController,
          ),
          if (selected.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in selected)
                  _SelectedChip(
                    label: item.name,
                    onRemove: () => onRemove(item.id),
                  ),
              ],
            ),
          ],
        ],
      );
    },
    loading: () => const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Center(child: CircularProgressIndicator()),
    ),
    error: (_, _) => Row(
      children: [
        const Expanded(child: Text('자격증 목록을 불러오지 못했어요.')),
        TextButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

/// 검색해서 고르는 필터의 공통 입력창. 입력하면 드롭다운으로 후보를 보여주고,
/// 고르면 [onSelected]로 알린다.
///
/// 후보는 두 가지 중 하나로 준다: 미리 받아 둔 [options](예: 자격증 카탈로그)를
/// 그 자리에서 거르거나, 입력마다 [onSearch]로 서버에서 찾아 온다(예: 전국 지역).
class _SearchAddField<T extends Object> extends StatelessWidget {
  const _SearchAddField({
    required this.hintText,
    required this.labelOf,
    required this.onSelected,
    required this.onController,
    this.options,
    this.onSearch,
  }) : assert(options != null || onSearch != null);

  final String hintText;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;
  final ValueChanged<TextEditingController> onController;

  /// 미리 받아 둔 후보. 있으면 입력어로 클라이언트에서 거른다.
  final List<T>? options;

  /// 입력마다 서버에서 후보를 찾아 오는 비동기 검색. 있으면 [options] 대신 쓴다.
  final Future<Iterable<T>> Function(String query)? onSearch;

  @override
  Widget build(BuildContext context) => Autocomplete<T>(
    displayStringForOption: labelOf,
    optionsBuilder: (value) {
      final query = value.text.trim();
      if (onSearch != null) return onSearch!(query);
      final all = options ?? const [];
      if (query.isEmpty) return all;
      return all.where((option) => labelOf(option).contains(query));
    },
    onSelected: onSelected,
    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
      onController(controller);
      return TextField(
        controller: controller,
        focusNode: focusNode,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onSubmitted: (_) => onFieldSubmitted(),
      );
    },
    optionsViewBuilder: (context, onSelected, opts) => Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 240),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            itemCount: opts.length,
            itemBuilder: (context, index) {
              final option = opts.elementAt(index);
              return ListTile(
                title: Text(labelOf(option)),
                onTap: () => onSelected(option),
              );
            },
          ),
        ),
      ),
    ),
  );
}

/// 한 카테고리(근무 조건 등)의 제목과 선택 칩들. 카탈로그는 서버에서 오므로
/// 로딩·오류 표면을 각 구역이 스스로 가진다.
class _CategorySection<T> extends StatelessWidget {
  const _CategorySection({
    required this.title,
    required this.state,
    required this.selectedIds,
    required this.idOf,
    required this.labelOf,
    required this.onToggle,
    required this.onRetry,
  });

  final String title;
  final AsyncValue<List<T>> state;
  final Set<int> selectedIds;
  final int Function(T) idOf;
  final String Function(T) labelOf;
  final ValueChanged<int> onToggle;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _SectionTitle(title),
      const SizedBox(height: 12),
      state.when(
        data: (options) => options.isEmpty
            ? const Text('선택할 수 있는 항목이 없어요.', style: TextStyle(color: muted))
            : Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in options)
                    _KeywordChip(
                      label: labelOf(option),
                      selected: selectedIds.contains(idOf(option)),
                      onTap: () => onToggle(idOf(option)),
                    ),
                ],
              ),
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => Row(
          children: [
            const Expanded(child: Text('목록을 불러오지 못했어요.')),
            TextButton(onPressed: onRetry, child: const Text('다시 시도')),
          ],
        ),
      ),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
  );
}

/// 켜고 끌 수 있는 키워드 칩 하나(근무 조건·근무 시간처럼 카탈로그를 펴는 칩).
class _KeywordChip extends StatelessWidget {
  const _KeywordChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    backgroundColor: paper,
    selectedColor: blueSoft,
    labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
    side: BorderSide(color: selected ? blue : const Color(0xFFC5C6D0)),
    showCheckmark: false,
    onSelected: (_) => onTap(),
  );
}

/// 검색으로 고른 항목(지역·자격증)을 보여주는 칩. X로 뺀다.
class _SelectedChip extends StatelessWidget {
  const _SelectedChip({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => InputChip(
    label: Text(label),
    onDeleted: onRemove,
    backgroundColor: blueSoft,
    labelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
    side: const BorderSide(color: blue),
  );
}
