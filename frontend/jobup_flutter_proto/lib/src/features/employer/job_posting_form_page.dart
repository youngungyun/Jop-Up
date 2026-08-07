import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../address/models/address.dart';
import '../address/providers/address_providers.dart';
import '../profile/models/certificate.dart';
import '../profile/providers/certificate_providers.dart';
import 'job_posting_review_page.dart';
import 'models/job_posting.dart';

/// 공고 작성 폼.
///
/// 요구사항에 따라 성별·연령 조건 입력 필드를 두지 않는다 — 실수로 추가하지
/// 않도록 이 파일에는 그런 필드가 없어야 한다 (검증은
/// test/debug/employer_job_posting_flow_test.dart에서 화면 텍스트로 확인한다).
class JobPostingFormPage extends StatefulWidget {
  const JobPostingFormPage({super.key, this.initialPosting});

  final JobPosting? initialPosting;

  @override
  State<JobPostingFormPage> createState() => _JobPostingFormPageState();
}

class _JobPostingFormPageState extends State<JobPostingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _payAmountController = TextEditingController();
  final _capacityController = TextEditingController();
  final _trustScoreController = TextEditingController();

  /// 필수 자격증으로 고른 자격증 ID들. 검색 드롭다운에서 골라 담는다.
  final Set<int> _requiredCertificationIds = <int>{};

  DateTime? _workStartAt;
  DateTime? _workEndAt;
  DateTime? _applicationDeadline;
  String? _workStartError;
  String? _workEndError;
  String? _deadlineError;

  /// 주소 검색에서 항목을 고르면 채워진다. 고른 뒤 텍스트를 더 고치면
  /// 표시된 문구와 어긋나므로 [_onLocationEdited]에서 비운다.
  AddressSuggestion? _selectedAddress;

  @override
  void initState() {
    super.initState();
    final posting = widget.initialPosting;
    if (posting != null) {
      _titleController.text = posting.title;
      _descriptionController.text = posting.description;
      _locationController.text = posting.addressBase ?? posting.location;
      _payAmountController.text = '${posting.payAmount}';
      _capacityController.text = '${posting.capacity}';
      _requiredCertificationIds.addAll(
        posting.requiredCertifications.map((c) => c.id),
      );
      _trustScoreController.text = posting.minTrustScore?.toString() ?? '';
      _workStartAt = posting.workStartAt;
      _workEndAt = posting.workEndAt;
      _applicationDeadline = posting.applicationDeadline;
      if (posting.addressBase?.isNotEmpty == true &&
          posting.bcode?.isNotEmpty == true &&
          posting.sigunguCode?.isNotEmpty == true &&
          posting.sido?.isNotEmpty == true &&
          posting.sigungu?.isNotEmpty == true) {
        _selectedAddress = AddressSuggestion(
          roadAddress: posting.addressBase!,
          jibunAddress: '',
          zipCode: '',
          bcode: posting.bcode!,
          sigunguCode: posting.sigunguCode!,
          sido: posting.sido!,
          sigungu: posting.sigungu!,
        );
      }
    }
    _locationController.addListener(_onLocationEdited);
  }

  void _onLocationEdited() {
    if (_selectedAddress != null &&
        _locationController.text != _selectedAddress!.roadAddress) {
      setState(() => _selectedAddress = null);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.removeListener(_onLocationEdited);
    _locationController.dispose();
    _payAmountController.dispose();
    _capacityController.dispose();
    _trustScoreController.dispose();
    super.dispose();
  }

  /// 달력·시계 다이얼로그에서 구인자 강조색을 걷어낸다.
  ///
  /// 구인자 강조색(자줏빛 붉은 계열)이 씨앗색이라 선택 표시뿐 아니라 다이얼로그
  /// 바탕과 시계판까지 붉게 물든다. 화면을 가득 덮은 붉은 면 위에서 날짜를 고르면
  /// 눈이 금방 피로해진다. 이 다이얼로그는 값을 고르는 도구일 뿐 역할을 드러낼
  /// 자리가 아니라서, 바탕은 무채색으로 두고 선택 표시만 차분한 파랑을 쓴다.
  Widget _calmPickerTheme(BuildContext context, Widget? child) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: blue,
          onPrimary: Colors.white,
          primaryContainer: blueSoft,
          onPrimaryContainer: AppPalette.worker.onAccentTint,
          // 시계 다이얼로그의 오전·오후 토글이 쓰는 자리.
          tertiaryContainer: blueSoft,
          onTertiaryContainer: AppPalette.worker.onAccentTint,
          // 아래부터가 붉은 바탕의 정체다. 다이얼로그 면은 surfaceContainerHigh,
          // 시계판과 시·분 칸은 surfaceContainerHighest에서 색을 가져온다.
          surface: Colors.white,
          onSurface: ink,
          onSurfaceVariant: muted,
          surfaceContainer: Colors.white,
          surfaceContainerLow: Colors.white,
          surfaceContainerHigh: Colors.white,
          surfaceContainerHighest: pickerFill,
          // Material 3은 떠 있는 면에 강조색을 옅게 섞는다. 비워 두면 위에서
          // 무채색으로 지정한 바탕이 다시 붉게 돌아온다.
          surfaceTint: Colors.transparent,
        ),
      ),
      child: child!,
    );
  }

  Future<void> _pickWorkStart() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      builder: _calmPickerTheme,
      initialDate: _workStartAt ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      builder: _calmPickerTheme,
      initialTime: _workStartAt != null
          ? TimeOfDay(hour: _workStartAt!.hour, minute: _workStartAt!.minute)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;

    setState(() {
      _workStartAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _workStartError = null;
    });
  }

  Future<void> _pickWorkEnd() async {
    final start = _workStartAt;
    if (start == null) {
      setState(() => _workStartError = '근무 시작을 먼저 선택해 주세요.');
      return;
    }
    final startDate = DateTime(start.year, start.month, start.day);

    // 기본 날짜는 근무 시작 날짜로 한다. 이미 골라둔 종료 날짜가 시작보다
    // 이르면(시작을 나중에 바꾼 경우) 그 값을 버리고 다시 시작 날짜로 되돌린다.
    final initialDate = _workEndAt != null && !_workEndAt!.isBefore(startDate)
        ? _workEndAt!
        : start;
    final date = await showDatePicker(
      context: context,
      builder: _calmPickerTheme,
      initialDate: initialDate,
      firstDate: startDate,
      lastDate: startDate.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final defaultEndTime = TimeOfDay(
      hour: (start.hour + 4) % 24,
      minute: start.minute,
    );
    final time = await showTimePicker(
      context: context,
      builder: _calmPickerTheme,
      initialTime: _workEndAt != null
          ? TimeOfDay(hour: _workEndAt!.hour, minute: _workEndAt!.minute)
          : defaultEndTime,
    );
    if (time == null || !mounted) return;

    setState(() {
      _workEndAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _workEndError = null;
    });
  }

  /// 모집 마감 일시. 근무 시작보다 늦을 수 없다(서버 CHECK 제약과 동일한 규칙).
  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      builder: _calmPickerTheme,
      initialDate: _applicationDeadline ?? _workStartAt ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      builder: _calmPickerTheme,
      initialTime: _applicationDeadline != null
          ? TimeOfDay(
              hour: _applicationDeadline!.hour,
              minute: _applicationDeadline!.minute,
            )
          : TimeOfDay.now(),
    );
    if (time == null || !mounted) return;

    setState(() {
      _applicationDeadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _deadlineError = null;
    });
  }

  void _submit() {
    final formIsValid = _formKey.currentState?.validate() ?? false;

    final start = _workStartAt;
    final end = _workEndAt;
    final deadline = _applicationDeadline;
    String? startError = start == null ? '근무 시작 일시를 선택해 주세요.' : null;
    String? endError = end == null ? '근무 종료 일시를 선택해 주세요.' : null;
    String? deadlineError = deadline == null ? '모집 마감 일시를 선택해 주세요.' : null;
    if (start != null && end != null && !end.isAfter(start)) {
      endError = '근무 종료는 시작 이후로 선택해 주세요.';
    }
    if (deadline != null && start != null && deadline.isAfter(start)) {
      deadlineError = '모집 마감은 근무 시작 전으로 선택해 주세요.';
    }
    if (deadline != null && !deadline.isAfter(DateTime.now())) {
      deadlineError = '모집 마감은 지금 이후로 선택해 주세요.';
    }
    setState(() {
      _workStartError = startError;
      _workEndError = endError;
      _deadlineError = deadlineError;
    });
    if (!formIsValid ||
        start == null ||
        end == null ||
        deadline == null ||
        endError != null ||
        deadlineError != null) {
      return;
    }

    final draft = JobPostingDraft(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      workStartAt: start,
      workEndAt: end,
      applicationDeadline: deadline,
      location: _locationController.text.trim(),
      payAmount: int.parse(_payAmountController.text.trim()),
      capacity: int.parse(_capacityController.text.trim()),
      requiredCertificationIds: _requiredCertificationIds.toList(),
      minTrustScore: _trustScoreController.text.trim().isEmpty
          ? null
          : int.parse(_trustScoreController.text.trim()),
      zipCode: _selectedAddress?.zipCode,
      bcode: _selectedAddress?.bcode,
      sigunguCode: _selectedAddress?.sigunguCode,
      sido: _selectedAddress?.sido,
      sigungu: _selectedAddress?.sigungu,
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => JobPostingReviewPage(
          draft: draft,
          postingId: widget.initialPosting?.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.initialPosting == null ? '공고 등록' : '공고 수정'),
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              key: const Key('employer-form-title'),
              controller: _titleController,
              decoration: _fieldDecoration(
                accent: Theme.of(context).colorScheme.primary,
                label: '근무 내용 (필수)',
                helperText: '예: 반찬가게 포장 보조',
              ),
              textInputAction: TextInputAction.next,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) =>
                  validateRequiredText(value, message: '근무 내용을 입력해 주세요.'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('employer-form-description'),
              controller: _descriptionController,
              decoration: _fieldDecoration(
                accent: Theme.of(context).colorScheme.primary,
                label: '상세 설명 (필수)',
                helperText: '할 일을 구체적으로 적어주세요',
              ),
              minLines: 2,
              maxLines: 4,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) =>
                  validateRequiredText(value, message: '상세 설명을 입력해 주세요.'),
            ),
            const SizedBox(height: 16),
            _WorkAtField(
              label: '근무 시작 (필수)',
              text: _workStartAt?.toEmployerFormLabel,
              placeholder: '시작 날짜와 시간을 선택해 주세요',
              errorText: _workStartError,
              onTap: _pickWorkStart,
            ),
            const SizedBox(height: 16),
            _WorkAtField(
              label: '근무 종료 (필수)',
              text: _workEndAt?.toEmployerFormLabel,
              placeholder: '종료 날짜와 시간을 선택해 주세요',
              errorText: _workEndError,
              onTap: _pickWorkEnd,
            ),
            const SizedBox(height: 16),
            _WorkAtField(
              label: '모집 마감 (필수)',
              text: _applicationDeadline?.toEmployerFormLabel,
              placeholder: '언제까지 지원을 받을지 선택해 주세요',
              errorText: _deadlineError,
              onTap: _pickDeadline,
            ),
            const SizedBox(height: 16),
            _AddressSearchField(
              controller: _locationController,
              selectedAddress: _selectedAddress,
              onSelected: (address) =>
                  setState(() => _selectedAddress = address),
            ),
            const SizedBox(height: 20),
            Text('급여', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('employer-form-pay-amount'),
              controller: _payAmountController,
              decoration: _fieldDecoration(
                accent: Theme.of(context).colorScheme.primary,
                label: '총 지급액 (필수)',
                helperText: '근무 전체에 대해 1명에게 줄 금액이에요 (원)',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => validatePositiveInteger(
                value,
                emptyMessage: '금액을 입력해 주세요.',
                invalidMessage: '금액은 0보다 큰 숫자로 입력해 주세요.',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('employer-form-capacity'),
              controller: _capacityController,
              decoration: _fieldDecoration(
                accent: Theme.of(context).colorScheme.primary,
                label: '모집 정원 (필수)',
                helperText: '숫자만 입력해요 (명)',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => validatePositiveInteger(
                value,
                emptyMessage: '모집 정원을 입력해 주세요.',
                invalidMessage: '모집 정원은 1명 이상 숫자로 입력해 주세요.',
              ),
            ),
            const SizedBox(height: 20),
            Text('선택 입력', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            Text(
              '필수 자격증',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '검색해서 고르면 아래에 추가돼요. 없어도 등록할 수 있어요.',
              style: TextStyle(color: Theme.of(context).hintColor, fontSize: 12),
            ),
            const SizedBox(height: 8),
            _RequiredCertificationField(
              selectedIds: _requiredCertificationIds,
              onAdd: (id) => setState(() => _requiredCertificationIds.add(id)),
              onRemove: (id) =>
                  setState(() => _requiredCertificationIds.remove(id)),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('employer-form-trust-score'),
              controller: _trustScoreController,
              decoration: _fieldDecoration(
                accent: Theme.of(context).colorScheme.primary,
                label: '신뢰 점수 하한',
                helperText: '0~100, 입력하지 않으면 제한이 없어요',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validateOptionalTrustScore,
            ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('employer-form-submit'),
              onPressed: _submit,
              child: Text(widget.initialPosting == null ? '공고 등록' : '공고 수정'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// 필수 자격증 검색·선택 입력란. 입력하면 자격증 카탈로그에서 후보를 드롭다운으로
/// 보여주고, 고르면 아래에 칩으로 쌓인다. 부모는 [selectedIds]만 들고 있고,
/// 추가·삭제는 [onAdd]·[onRemove]로 알린다.
class _RequiredCertificationField extends ConsumerStatefulWidget {
  const _RequiredCertificationField({
    required this.selectedIds,
    required this.onAdd,
    required this.onRemove,
  });

  final Set<int> selectedIds;
  final ValueChanged<int> onAdd;
  final ValueChanged<int> onRemove;

  @override
  ConsumerState<_RequiredCertificationField> createState() =>
      _RequiredCertificationFieldState();
}

class _RequiredCertificationFieldState
    extends ConsumerState<_RequiredCertificationField> {
  // Autocomplete가 만들어 주는 입력 컨트롤러. 하나 고른 뒤 비워 다음을 바로 치게 한다.
  TextEditingController? _controller;

  @override
  Widget build(BuildContext context) {
    final catalogState = ref.watch(certificateCatalogProvider);
    return catalogState.when(
      data: (catalog) {
        final available = catalog
            .where((item) => !widget.selectedIds.contains(item.id))
            .toList(growable: false);
        final selected = catalog
            .where((item) => widget.selectedIds.contains(item.id))
            .toList(growable: false);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Autocomplete<CertificateCatalogItem>(
              displayStringForOption: (item) => item.name,
              optionsBuilder: (value) {
                final query = value.text.trim();
                if (query.isEmpty) return available;
                return available.where((item) => item.name.contains(query));
              },
              onSelected: (item) {
                widget.onAdd(item.id);
                _controller?.clear();
              },
              fieldViewBuilder:
                  (context, controller, focusNode, onFieldSubmitted) {
                    _controller = controller;
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: '자격증 검색 (예: 운전면허)',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onSubmitted: (_) => onFieldSubmitted(),
                    );
                  },
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final option = options.elementAt(index);
                        return ListTile(
                          title: Text(option.name),
                          onTap: () => onSelected(option),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            if (selected.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in selected)
                    InputChip(
                      label: Text(item.name),
                      onDeleted: () => widget.onRemove(item.id),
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
          TextButton(
            onPressed: () => ref.invalidate(certificateCatalogProvider),
            child: const Text('다시 시도'),
          ),
        ],
      ),
    );
  }
}

/// 근무 장소 입력란. 입력한 글자를 GET /api/addresses로 검색해서 드롭다운으로
/// 후보를 보여준다. 후보를 고르면 도로명 주소로 채워지고, [onSelected]로
/// 행정구역 코드 등 상세 정보를 부모에게 전달한다. 지역 기반 공고 조회에
/// 필요한 코드가 누락되지 않도록 반드시 검색 결과를 골라야 한다.
class _AddressSearchField extends ConsumerStatefulWidget {
  const _AddressSearchField({
    required this.controller,
    required this.selectedAddress,
    required this.onSelected,
  });

  final TextEditingController controller;
  final AddressSuggestion? selectedAddress;
  final ValueChanged<AddressSuggestion> onSelected;

  @override
  ConsumerState<_AddressSearchField> createState() =>
      _AddressSearchFieldState();
}

class _AddressSearchFieldState extends ConsumerState<_AddressSearchField> {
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
    widget.controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onTextChanged);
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
    final keyword = widget.controller.text.trim();
    _debounce?.cancel();
    if (keyword.length < 2) {
      _requestId++;
      setState(() {
        _suggestions = const [];
        _isLoading = false;
        _error = null;
      });
      _removeOverlay();
      return;
    }
    // 타이핑할 때마다 요청하지 않고, 잠깐 멈췄을 때만 검색한다.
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
      final repository = ref.read(addressRepositoryProvider);
      final result = await repository.search(keyword: keyword);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _suggestions = result;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _error = '주소를 검색하지 못했어요.';
        _suggestions = const [];
      });
    }
    if (_focusNode.hasFocus) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _select(AddressSuggestion address) {
    widget.controller.text = address.roadAddress;
    // controller listener가 선택된 전체 주소를 다시 검색하도록 예약한 타이머를
    // 취소한다. 선택 한 번당 주소 API 요청도 한 번으로 끝나야 한다.
    _debounce?.cancel();
    widget.controller.selection = TextSelection.collapsed(
      offset: widget.controller.text.length,
    );
    widget.onSelected(address);
    _requestId++;
    setState(() {
      _suggestions = const [];
      _error = null;
    });
    _removeOverlay();
    _focusNode.unfocus();
  }

  void _showOverlay() {
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    _overlayEntry?.markNeedsBuild();
    if (_overlayEntry != null) return;

    final width = renderObject.size.width;
    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: width,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, renderObject.size.height + 4),
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            child: _AddressSuggestionsList(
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
    child: TextFormField(
      key: const Key('employer-form-location'),
      controller: widget.controller,
      focusNode: _focusNode,
      decoration: _fieldDecoration(
        accent: Theme.of(context).colorScheme.primary,
        label: '근무 장소 (필수)',
        helperText: '두 글자 이상 입력한 뒤 검색 결과에서 선택해 주세요',
      ),
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) => validateSelectedWorkLocation(
        value,
        selectedAddress: widget.selectedAddress,
      ),
    ),
  );
}

class _AddressSuggestionsList extends StatelessWidget {
  const _AddressSuggestionsList({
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
      constraints: const BoxConstraints(maxHeight: 260),
      child: ListView.separated(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: suggestions.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final address = suggestions[index];
          return ListTile(
            title: Text(address.roadAddress),
            subtitle: Text(address.jibunAddress),
            onTap: () => onSelected(address),
          );
        },
      ),
    );
  }
}

class _WorkAtField extends StatelessWidget {
  const _WorkAtField({
    required this.label,
    required this.text,
    required this.placeholder,
    required this.errorText,
    required this.onTap,
  });

  final String label;
  final String? text;
  final String placeholder;
  final String? errorText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: InputDecorator(
      decoration:
          _fieldDecoration(
            accent: Theme.of(context).colorScheme.primary,
            label: label,
          ).copyWith(
            errorText: errorText,
            suffixIcon: const Icon(Icons.calendar_today_outlined),
          ),
      child: Text(text ?? placeholder),
    ),
  );
}

extension on DateTime {
  String get toEmployerFormLabel {
    final period = hour < 12 ? '오전' : '오후';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minuteLabel = minute.toString().padLeft(2, '0');
    return '$year년 $month월 $day일 $period $hour12:$minuteLabel';
  }
}

InputDecoration _fieldDecoration({
  required String label,
  required Color accent,
  String? helperText,
}) => InputDecoration(
  labelText: label,
  helperText: helperText,
  border: const OutlineInputBorder(),
  enabledBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: Colors.black26),
  ),
  focusedBorder: OutlineInputBorder(
    borderSide: BorderSide(color: accent, width: 2),
  ),
  errorBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: _formError, width: 2),
  ),
  focusedErrorBorder: const OutlineInputBorder(
    borderSide: BorderSide(color: _formError, width: 2),
  ),
  errorStyle: const TextStyle(color: _formError, fontWeight: FontWeight.w600),
);

const _formError = Color(0xFFBA1A1A);

String? validateRequiredText(String? value, {required String message}) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? message : null;
}

String? validateSelectedWorkLocation(
  String? value, {
  required AddressSuggestion? selectedAddress,
}) {
  final requiredError = validateRequiredText(value, message: '근무 장소를 입력해 주세요.');
  if (requiredError != null) return requiredError;
  if (selectedAddress == null || selectedAddress.roadAddress != value!.trim()) {
    return '검색 결과에서 근무 장소를 선택해 주세요.';
  }
  return null;
}

String? validatePositiveInteger(
  String? value, {
  required String emptyMessage,
  required String invalidMessage,
}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return emptyMessage;
  final parsed = int.tryParse(trimmed);
  if (parsed == null || parsed <= 0) return invalidMessage;
  return null;
}

String? validateOptionalTrustScore(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  final parsed = int.tryParse(trimmed);
  if (parsed == null || parsed < 0 || parsed > 100) {
    return '신뢰 점수는 0~100 사이 숫자로 입력해 주세요.';
  }
  return null;
}
