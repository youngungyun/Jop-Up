import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/address.dart';
import '../providers/address_providers.dart';

const interestDistrictSearchFieldKey = ValueKey<String>(
  'interest-district-search-field',
);

/// 도로명주소 API 결과를 입력란 아래 드롭다운으로 보여주는 공통 검색 필드.
///
/// 두 글자 이상 입력하고 잠시 멈추면 `GET /api/addresses`를 호출한다. 선택한
/// 결과 전체를 전달하므로 호출 화면은 시군구 이름뿐 아니라 행정구역 코드도
/// 함께 저장할 수 있다.
class AddressSearchDropdown extends ConsumerStatefulWidget {
  const AddressSearchDropdown({
    super.key,
    required this.enabled,
    required this.onSelected,
  });

  final bool enabled;
  final Future<void> Function(AddressSuggestion address) onSelected;

  @override
  ConsumerState<AddressSearchDropdown> createState() =>
      _AddressSearchDropdownState();
}

class _AddressSearchDropdownState extends ConsumerState<AddressSearchDropdown> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _debounce;
  List<AddressSuggestion> _suggestions = const [];
  bool _isLoading = false;
  String? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant AddressSearchDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _debounce?.cancel();
      _removeOverlay();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller
      ..removeListener(_onTextChanged)
      ..dispose();
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _removeOverlay();
    super.dispose();
  }

  void _onFocusChanged() {
    if (!_focusNode.hasFocus) {
      _removeOverlay();
    } else if (_suggestions.isNotEmpty || _isLoading || _error != null) {
      _showOverlay();
    }
  }

  void _onTextChanged() {
    final keyword = _controller.text.trim();
    _debounce?.cancel();
    if (!widget.enabled || keyword.length < 2) {
      _requestId++;
      setState(() {
        _suggestions = const [];
        _isLoading = false;
        _error = null;
      });
      _removeOverlay();
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => _search(keyword),
    );
  }

  Future<void> _search(String keyword) async {
    final requestId = ++_requestId;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _showOverlay();

    try {
      final result = await ref
          .read(addressRepositoryProvider)
          .search(keyword: keyword);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _suggestions = result;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _suggestions = const [];
        _error = '주소를 검색하지 못했어요. 다시 시도해 주세요.';
      });
    }

    if (_focusNode.hasFocus) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  Future<void> _select(AddressSuggestion address) async {
    _debounce?.cancel();
    _requestId++;
    setState(() {
      _suggestions = const [];
      _isLoading = false;
      _error = null;
    });
    _removeOverlay();
    _focusNode.unfocus();

    await widget.onSelected(address);
    if (!mounted) return;
    _controller.clear();
  }

  void _showOverlay() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    _overlayEntry?.markNeedsBuild();
    if (_overlayEntry != null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: renderObject.size.width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, renderObject.size.height + 4),
          child: Material(
            elevation: 5,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(12),
            child: _AddressSuggestionList(
              isLoading: _isLoading,
              error: _error,
              suggestions: _suggestions,
              onSelected: _select,
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
    link: _layerLink,
    child: TextField(
      key: interestDistrictSearchFieldKey,
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      decoration: const InputDecoration(
        labelText: '도로명이나 지역 이름',
        hintText: '예: 광주 광산구',
        helperText: '두 글자 이상 입력한 뒤 검색 결과에서 선택해 주세요',
        prefixIcon: Icon(Icons.search),
      ),
    ),
  );
}

class _AddressSuggestionList extends StatelessWidget {
  const _AddressSuggestionList({
    required this.isLoading,
    required this.error,
    required this.suggestions,
    required this.onSelected,
  });

  final bool isLoading;
  final String? error;
  final List<AddressSuggestion> suggestions;
  final ValueChanged<AddressSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    if (isLoading && suggestions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('주소 검색 중...'),
          ],
        ),
      );
    }
    if (error != null) {
      return Padding(padding: const EdgeInsets.all(16), child: Text(error!));
    }
    if (suggestions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('일치하는 주소가 없어요'),
      );
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 280),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final address = suggestions[index];
          final districtLabel = '${address.sido} ${address.sigungu}';
          return Semantics(
            button: true,
            label: '$districtLabel 관심 지역 추가',
            child: ListTile(
              key: ValueKey<String>(
                'interest-district-address-${address.bcode}',
              ),
              leading: const Icon(Icons.add_location_alt_outlined),
              title: Text(districtLabel),
              subtitle: Text(address.roadAddress),
              onTap: () => onSelected(address),
            ),
          );
        },
      ),
    );
  }
}
