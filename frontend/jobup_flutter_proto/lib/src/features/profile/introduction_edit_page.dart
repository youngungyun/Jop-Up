import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets/common_widgets.dart';
import 'providers/introduction_providers.dart';

class IntroductionEditPage extends ConsumerStatefulWidget {
  const IntroductionEditPage({super.key});

  @override
  ConsumerState<IntroductionEditPage> createState() =>
      _IntroductionEditPageState();
}

class _IntroductionEditPageState extends ConsumerState<IntroductionEditPage> {
  final _introductionController = TextEditingController();
  bool _prefilled = false;

  @override
  void dispose() {
    _introductionController.dispose();
    super.dispose();
  }

  void _submit() {
    ref
        .read(introductionEditProvider.notifier)
        .submitIntroduction(_introductionController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final introductionState = ref.watch(introductionProvider);

    ref.listen<AsyncValue<void>>(introductionEditProvider, (previous, next) {
      final wasSubmitting = previous?.isLoading ?? false;
      if (wasSubmitting && next.hasValue) {
        Navigator.of(context).pop();
        showAppSnackBar(context, '한 줄 소개를 저장했어요.');
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('나를 한 줄로')),
      body: SafeArea(
        child: introductionState.when(
          data: (introduction) {
            if (!_prefilled) {
              _introductionController.text = introduction;
              _prefilled = true;
            }
            return _buildBody(context);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('정보를 불러오지 못했어요.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => ref.invalidate(introductionProvider),
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final editState = ref.watch(introductionEditProvider);
    final isSubmitting = editState.isLoading;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text('구인자에게 보이는 짧은 소개예요. 안 쓰셔도 신청에 지장 없어요.'),
            const SizedBox(height: 16),
            TextField(
              controller: _introductionController,
              maxLength: 60,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '한 줄 소개',
                border: OutlineInputBorder(),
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
            const SizedBox(height: 12),
            FilledButton(
              onPressed: isSubmitting ? null : _submit,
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
    );
  }
}
