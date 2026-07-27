import 'package:flutter/material.dart';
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
  final _titleController = TextEditingController();
  final _periodController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  void _add() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref
        .read(workExperienceProvider.notifier)
        .add(
          title: _titleController.text.trim(),
          period: _periodController.text.trim(),
        );
    _titleController.clear();
    _periodController.clear();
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
                title: Text(item.title),
                subtitle: Text(item.period),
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
                controller: _titleController,
                decoration: const InputDecoration(labelText: '한 일 (예: 마트 진열)'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? '한 일을 입력해 주세요.'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _periodController,
                decoration: const InputDecoration(labelText: '기간 (예: 3년)'),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? '기간을 입력해 주세요.'
                    : null,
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
