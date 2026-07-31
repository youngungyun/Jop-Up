import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/district_option.dart';
import '../providers/district_providers.dart';

const interestDistrictSearchButtonKey = ValueKey<String>(
  'interest-district-search-button',
);
const interestDistrictSearchFieldKey = ValueKey<String>(
  'interest-district-search-field',
);
const districtSelectionCompleteButtonKey = ValueKey<String>(
  'district-selection-complete-button',
);

Future<List<DistrictOption>?> showDistrictSearchSheet(
  BuildContext context, {
  required Set<String> registeredCodes,
}) {
  return showModalBottomSheet<List<DistrictOption>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.94,
      child: DistrictSearchSheet(registeredCodes: registeredCodes),
    ),
  );
}

/// 배달 앱의 주소 검색처럼 별도 창에서 시·군·구를 찾고 여러 곳을 고르는 화면.
///
/// 상세 주소는 관심지역에 필요하지 않으므로 `/api/districts`의 시도·시군구만
/// 한 줄로 보여준다. 이미 저장된 지역은 다시 선택하지 못하게 표시한다.
class DistrictSearchSheet extends ConsumerStatefulWidget {
  const DistrictSearchSheet({super.key, required this.registeredCodes});

  final Set<String> registeredCodes;

  @override
  ConsumerState<DistrictSearchSheet> createState() =>
      _DistrictSearchSheetState();
}

class _DistrictSearchSheetState extends ConsumerState<DistrictSearchSheet> {
  final _controller = TextEditingController();
  final _selectedByCode = <String, DistrictOption>{};
  Timer? _debounce;
  List<DistrictOption> _districts = const [];
  bool _isLoading = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    super.dispose();
  }

  void _onTextChanged() {
    _debounce?.cancel();
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) {
      _requestId++;
      setState(() {
        _districts = const [];
        _isLoading = false;
        _error = null;
      });
      return;
    }

    setState(() {});
    _debounce = Timer(
      const Duration(milliseconds: 250),
      () => _search(keyword),
    );
  }

  Future<void> _search(String keyword) async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final result = await ref
          .read(districtRepositoryProvider)
          .search(keyword: keyword);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _districts = result;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _districts = const [];
        _isLoading = false;
        _error = '지역을 불러오지 못했어요.';
      });
    }
  }

  void _toggle(DistrictOption district) {
    if (widget.registeredCodes.contains(district.sigunguCode)) return;
    setState(() {
      if (_selectedByCode.containsKey(district.sigunguCode)) {
        _selectedByCode.remove(district.sigunguCode);
      } else {
        _selectedByCode[district.sigunguCode] = district;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _selectedByCode.length;

    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 16, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: '닫기',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '관심 지역 찾기',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: TextField(
              key: interestDistrictSearchFieldKey,
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '시·군·구를 검색해 주세요',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: '검색어 지우기',
                        onPressed: _controller.clear,
                        icon: const Icon(Icons.cancel),
                      ),
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('일하고 싶은 시·군·구를 선택해 주세요.'),
            ),
          ),
          const Divider(height: 1),
          Expanded(child: _resultBody()),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE1E2E8))),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: districtSelectionCompleteButtonKey,
                  onPressed: selectedCount == 0
                      ? null
                      : () => Navigator.pop(
                          context,
                          _selectedByCode.values.toList(growable: false),
                        ),
                  child: Text(
                    selectedCount == 0
                        ? '지역을 선택해 주세요'
                        : '$selectedCount개 지역 선택 완료',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultBody() {
    if (_controller.text.trim().isEmpty) {
      return const Center(
        child: Text('찾고 싶은 행정구역을 검색해 주세요.', textAlign: TextAlign.center),
      );
    }
    if (_isLoading && _districts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _search(_controller.text.trim()),
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }
    if (_districts.isEmpty) {
      return const Center(child: Text('일치하는 지역이 없어요.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _districts.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 68),
      itemBuilder: (context, index) {
        final district = _districts[index];
        final isRegistered = widget.registeredCodes.contains(
          district.sigunguCode,
        );
        final isSelected = _selectedByCode.containsKey(district.sigunguCode);
        return ListTile(
          key: ValueKey<String>(
            'interest-district-option-${district.sigunguCode}',
          ),
          enabled: !isRegistered,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 6,
          ),
          leading: CircleAvatar(
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.location_on_outlined,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
          title: Text(
            district.label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: isRegistered ? const Text('이미 등록한 지역') : null,
          trailing: isRegistered
              ? const Icon(Icons.check_circle)
              : Checkbox(
                  value: isSelected,
                  onChanged: (_) => _toggle(district),
                ),
          onTap: isRegistered ? null : () => _toggle(district),
        );
      },
    );
  }
}
