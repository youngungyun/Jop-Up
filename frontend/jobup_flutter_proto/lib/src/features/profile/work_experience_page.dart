import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/work_experience.dart';
import 'providers/work_experience_providers.dart';

class WorkExperiencePage extends ConsumerStatefulWidget {
  const WorkExperiencePage({super.key});

  @override
  ConsumerState<WorkExperiencePage> createState() => _WorkExperiencePageState();
}

class _WorkExperiencePageState extends ConsumerState<WorkExperiencePage> {
  final _formKey = GlobalKey<FormState>();
  final _detailsController = TextEditingController();
  final _workMonthController = TextEditingController();

  @override
  void dispose() {
    _detailsController.dispose();
    _workMonthController.dispose();
    super.dispose();
  }

  void _add() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref
        .read(workExperienceProvider.notifier)
        .add(
          details: _detailsController.text.trim(),
          workMonth: int.parse(_workMonthController.text.trim()),
        );
    _detailsController.clear();
    _workMonthController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final experiencesState = ref.watch(workExperienceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('해본 일')),
      body: SafeArea(
        child: experiencesState.when(
          data: (items) => _buildBody(context, items, isBusy: false),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('경력 정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(workExperienceProvider),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    List<WorkExperience> items, {
    required bool isBusy,
  }) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('등록된 경력이 없어요. 아래에서 추가해 보세요.'),
          )
        else
          ...items.map(
            (item) => Card(
              child: ListTile(
                title: Text(item.details),
                subtitle: Text(item.periodLabel),
                trailing: IconButton(
                  tooltip: '삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: isBusy
                      ? null
                      : () => ref
                            .read(workExperienceProvider.notifier)
                            .remove(item.id),
                ),
              ),
            ),
          ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _detailsController,
                decoration: const InputDecoration(labelText: '한 일 (예: 마트 진열)'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? '한 일을 입력해 주세요.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _workMonthController,
                decoration: const InputDecoration(
                  labelText: '얼마나 하셨어요? (개월 수)',
                  helperText: '예: 3년이면 36',
                  suffixText: '개월',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: _validateWorkMonth,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: isBusy ? null : _add,
                child: const Text('추가하기'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

String? _validateWorkMonth(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) return '얼마나 하셨는지 입력해 주세요.';

  final months = int.tryParse(text);
  if (months == null || months <= 0) return '1개월 이상으로 입력해 주세요.';
  return null;
}
