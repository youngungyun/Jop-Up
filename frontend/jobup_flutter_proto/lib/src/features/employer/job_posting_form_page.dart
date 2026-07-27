import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import 'job_posting_review_page.dart';
import 'models/job_posting.dart';

/// 공고 작성 폼.
///
/// 요구사항에 따라 성별·연령 조건 입력 필드를 두지 않는다 — 실수로 추가하지
/// 않도록 이 파일에는 그런 필드가 없어야 한다 (검증은
/// test/debug/employer_job_posting_flow_test.dart에서 화면 텍스트로 확인한다).
class JobPostingFormPage extends StatefulWidget {
  const JobPostingFormPage({super.key});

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
  final _qualificationController = TextEditingController();
  final _trustScoreController = TextEditingController();

  PayType _payType = PayType.hourly;
  DateTime? _workStartAt;
  DateTime? _workEndAt;
  DateTime? _applicationDeadline;
  String? _workStartError;
  String? _workEndError;
  String? _deadlineError;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _payAmountController.dispose();
    _capacityController.dispose();
    _qualificationController.dispose();
    _trustScoreController.dispose();
    super.dispose();
  }

  Future<void> _pickWorkStart() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _workStartAt ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _workStartAt != null
          ? TimeOfDay(hour: _workStartAt!.hour, minute: _workStartAt!.minute)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;

    setState(() {
      _workStartAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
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
      initialDate: initialDate,
      firstDate: startDate,
      lastDate: startDate.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final defaultEndTime = TimeOfDay(hour: (start.hour + 4) % 24, minute: start.minute);
    final time = await showTimePicker(
      context: context,
      initialTime: _workEndAt != null
          ? TimeOfDay(hour: _workEndAt!.hour, minute: _workEndAt!.minute)
          : defaultEndTime,
    );
    if (time == null || !mounted) return;

    setState(() {
      _workEndAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _workEndError = null;
    });
  }

  /// 모집 마감 일시. 근무 시작보다 늦을 수 없다(서버 CHECK 제약과 동일한 규칙).
  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _applicationDeadline ?? _workStartAt ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _applicationDeadline != null
          ? TimeOfDay(
              hour: _applicationDeadline!.hour,
              minute: _applicationDeadline!.minute,
            )
          : TimeOfDay.now(),
    );
    if (time == null || !mounted) return;

    setState(() {
      _applicationDeadline =
          DateTime(date.year, date.month, date.day, time.hour, time.minute);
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
      payType: _payType,
      payAmount: int.parse(_payAmountController.text.trim()),
      capacity: int.parse(_capacityController.text.trim()),
      requiredQualification: _qualificationController.text.trim().isEmpty
          ? null
          : _qualificationController.text.trim(),
      minTrustScore: _trustScoreController.text.trim().isEmpty
          ? null
          : int.parse(_trustScoreController.text.trim()),
    );

    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => JobPostingReviewPage(draft: draft)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('공고 등록')),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              key: const Key('employer-form-title'),
              controller: _titleController,
              decoration: _fieldDecoration(label: '근무 내용 (필수)', helperText: '예: 반찬가게 포장 보조'),
              textInputAction: TextInputAction.next,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => validateRequiredText(value, message: '근무 내용을 입력해 주세요.'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('employer-form-description'),
              controller: _descriptionController,
              decoration: _fieldDecoration(label: '상세 설명 (필수)', helperText: '할 일을 구체적으로 적어주세요'),
              minLines: 2,
              maxLines: 4,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => validateRequiredText(value, message: '상세 설명을 입력해 주세요.'),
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
            TextFormField(
              key: const Key('employer-form-location'),
              controller: _locationController,
              decoration: _fieldDecoration(label: '근무 장소 (필수)'),
              textInputAction: TextInputAction.next,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (value) => validateRequiredText(value, message: '근무 장소를 입력해 주세요.'),
            ),
            const SizedBox(height: 20),
            Text('급여', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<PayType>(
              segments: PayType.values
                  .map((type) => ButtonSegment(value: type, label: Text(type.label)))
                  .toList(),
              selected: {_payType},
              onSelectionChanged: (selection) => setState(() => _payType = selection.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('employer-form-pay-amount'),
              controller: _payAmountController,
              decoration: _fieldDecoration(
                label: '${_payType.label} 금액 (필수)',
                helperText: '숫자만 입력해요 (원)',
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
              decoration: _fieldDecoration(label: '모집 정원 (필수)', helperText: '숫자만 입력해요 (명)'),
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
            const SizedBox(height: 8),
            TextFormField(
              controller: _qualificationController,
              decoration: _fieldDecoration(
                label: '필수 자격 조건',
                helperText: '입력하지 않아도 등록할 수 있어요',
              ),
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('employer-form-trust-score'),
              controller: _trustScoreController,
              decoration: _fieldDecoration(
                label: '신뢰 점수 하한',
                helperText: '0~100, 입력하지 않으면 제한이 없어요',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validateOptionalTrustScore,
            ),
            const SizedBox(height: 28),
            FilledButton(onPressed: _submit, child: const Text('확인 화면으로')),
          ],
        ),
      ),
    ),
  );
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
      decoration: _fieldDecoration(label: label).copyWith(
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

InputDecoration _fieldDecoration({required String label, String? helperText}) => InputDecoration(
  labelText: label,
  helperText: helperText,
  border: const OutlineInputBorder(),
  enabledBorder: const OutlineInputBorder(borderSide: BorderSide(color: Colors.black26)),
  focusedBorder: const OutlineInputBorder(borderSide: BorderSide(color: blue, width: 2)),
  errorBorder: const OutlineInputBorder(borderSide: BorderSide(color: _formError, width: 2)),
  focusedErrorBorder: const OutlineInputBorder(borderSide: BorderSide(color: _formError, width: 2)),
  errorStyle: const TextStyle(color: _formError, fontWeight: FontWeight.w600),
);

const _formError = Color(0xFFBA1A1A);

String? validateRequiredText(String? value, {required String message}) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? message : null;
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
