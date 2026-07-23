import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class AccessDeniedPage extends StatelessWidget {
  const AccessDeniedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const CircleAvatar(
                radius: 40,
                backgroundColor: Color(0xFFF1F3F5),
                child: Icon(Icons.lock_outline, size: 40, color: muted),
              ),
              const SizedBox(height: 24),
              const Text(
                '접근 권한이 없어요',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                '고용인 계정으로는 해당 기능을 사용할 수 없어요.\n계정을 확인하거나 홈으로 돌아가주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: muted, height: 1.5),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('이전 화면으로 돌아가기', style: TextStyle(fontSize: 16)),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
