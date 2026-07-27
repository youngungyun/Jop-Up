import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/certificate.dart';
import 'providers/certificate_providers.dart';

/// 자격증 이미지 업로드로 이름을 자동 인식하는 기능(AI OCR)은 별도 범위라 아직
/// 붙이지 않았다. 지금은 이름을 직접 입력해 등록하는 흐름만 제공한다.
class CertificatePage extends ConsumerStatefulWidget {
  const CertificatePage({super.key});

  @override
  ConsumerState<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends ConsumerState<CertificatePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _add() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(certificateProvider.notifier).add(_nameController.text.trim());
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final certificatesState = ref.watch(certificateProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('자격증 · 면허')),
      body: SafeArea(
        child: certificatesState.when(
          data: (items) => _buildBody(context, items, isBusy: false),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('자격증 정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(certificateProvider),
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
    List<Certificate> items, {
    required bool isBusy,
  }) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('등록된 자격증이 없어요. 아래에서 추가해 보세요.'),
          )
        else
          ...items.map(
            (item) => Card(
              child: ListTile(
                leading: const Icon(Icons.workspace_premium_outlined),
                title: Text(item.name),
                trailing: IconButton(
                  tooltip: '삭제',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: isBusy
                      ? null
                      : () => ref
                            .read(certificateProvider.notifier)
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
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: '자격증 이름 (예: 지게차운전기능사)',
                ),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? '자격증 이름을 입력해 주세요.'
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
