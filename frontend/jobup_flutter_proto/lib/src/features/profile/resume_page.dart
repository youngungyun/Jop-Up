import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'providers/certificate_providers.dart';
import 'providers/introduction_providers.dart';
import 'providers/work_experience_providers.dart';
import 'widgets/resume_module.dart';

class ResumePage extends ConsumerWidget {
  const ResumePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workExperiences = ref.watch(workExperienceProvider).value ?? [];
    final workExperienceDetail = workExperiences.isEmpty
        ? '아직 등록된 경력이 없어요. 눌러서 추가해 보세요.'
        : workExperiences
              .map((e) => '${e.details} ${e.periodLabel}')
              .join(' · ');

    final certificates = ref.watch(certificateProvider).value ?? [];
    final certificateDetail = certificates.isEmpty
        ? '지게차·조리사 같은 자격증이 있으면 등록해 보세요.'
        : certificates.map((c) => c.name).join(' · ');

    final introduction = ref.watch(introductionProvider).value ?? '';
    final introductionDetail = introduction.isEmpty
        ? '구인자에게 보이는 짧은 소개예요. 안 쓰셔도 신청에 지장 없어요.'
        : introduction;

    return Scaffold(
      appBar: AppBar(title: const Text('내 소개 카드')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: blueSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              '자격증을 등록하면 지금 신청할 수 있는 일이 3건 더 늘어나요.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 14),
          ResumeModule(
            icon: Icons.schedule,
            title: '일할 수 있는 시간',
            detail: '평일 오전 · 평일 점심 · 토요일 오전\n서서 하는 일 괜찮음 · 무거운 짐 제외',
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.profileAvailability),
          ),
          ResumeModule(
            icon: Icons.work_outline,
            title: '해본 일',
            detail: workExperienceDetail,
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.profileWorkExperience),
          ),
          ResumeModule(
            icon: Icons.workspace_premium_outlined,
            title: '자격증 · 면허',
            detail: certificateDetail,
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.profileCertificate),
          ),
          ResumeModule(
            icon: Icons.edit_outlined,
            title: '나를 한 줄로',
            detail: introductionDetail,
            onTap: () =>
                Navigator.pushNamed(context, AppRoutes.profileIntroduction),
          ),
        ],
      ),
    );
  }
}
