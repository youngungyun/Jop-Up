import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/common_widgets.dart';
import 'providers/profile_providers.dart';

class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});

  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _prefilled = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref
        .read(profileEditProvider.notifier)
        .submitBasicInfo(
          name: _nameController.text.trim(),
          phoneNumber: _phoneController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);

    ref.listen<AsyncValue<void>>(profileEditProvider, (previous, next) {
      final wasSubmitting = previous?.isLoading ?? false;
      if (wasSubmitting && next.hasValue) {
        Navigator.of(context).pop();
        showAppSnackBar(context, '기본 정보를 저장했어요.');
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('기본 정보 수정')),
      body: SafeArea(
        child: profileState.when(
          data: (profile) {
            if (!_prefilled) {
              _nameController.text = profile.name;
              _phoneController.text = profile.phoneNumber;
              _prefilled = true;
            }
            return _EditForm(
              formKey: _formKey,
              nameController: _nameController,
              phoneController: _phoneController,
              onSubmit: _submit,
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(profileProvider),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditForm extends ConsumerWidget {
  const _EditForm({
    required this.formKey,
    required this.nameController,
    required this.phoneController,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editState = ref.watch(profileEditProvider);
    final isSubmitting = editState.isLoading;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: '이름'),
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: _validateName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: phoneController,
                    decoration: const InputDecoration(
                      labelText: '연락처',
                      helperText: '숫자만 10~11자리로 입력해요',
                    ),
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: _validatePhone,
                  ),
                  if (editState.hasError) ...[
                    const SizedBox(height: 12),
                    Text(
                      '저장하지 못했어요. 다시 시도해 주세요.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: isSubmitting ? null : onSubmit,
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('저장하기'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return '이름을 입력해 주세요.';
  if (name.length > 30 || !RegExp(r'^[가-힣a-zA-Z\s]+$').hasMatch(name)) {
    return '이름 형식에 맞지 않습니다.';
  }
  return null;
}

String? _validatePhone(String? value) {
  if (value == null || value.isEmpty) return '연락처를 입력해 주세요.';
  return value.length >= 10 && value.length <= 11 ? null : '연락처 형식에 맞지 않습니다.';
}
