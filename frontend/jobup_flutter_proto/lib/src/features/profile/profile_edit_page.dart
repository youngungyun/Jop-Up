import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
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
      appBar: AppBar(title: const Text('프로필 수정')),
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
                  const SizedBox(height: 28),
                  Text(
                    '내 경험과 선호',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text('수정할 항목을 선택해 주세요.'),
                  const SizedBox(height: 12),
                  _ProfileEditLink(
                    icon: Icons.location_on_outlined,
                    title: '관심 지역',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.profileInterestDistricts,
                    ),
                  ),
                  _ProfileEditLink(
                    icon: Icons.badge_outlined,
                    title: '자격증·면허',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.profileCertificate,
                    ),
                  ),
                  _ProfileEditLink(
                    icon: Icons.work_outline,
                    title: '일해 본 경험',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.profileWorkExperience,
                    ),
                  ),
                  _ProfileEditLink(
                    icon: Icons.schedule,
                    title: '가능한 시간과 선호하는 일',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.profileAvailability,
                    ),
                  ),
                  _ProfileEditLink(
                    icon: Icons.notes_outlined,
                    title: '한 줄 소개',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.profileIntroduction,
                    ),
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

class _ProfileEditLink extends StatelessWidget {
  const _ProfileEditLink({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      trailing: const Icon(Icons.edit_outlined),
      onTap: onTap,
    ),
  );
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
