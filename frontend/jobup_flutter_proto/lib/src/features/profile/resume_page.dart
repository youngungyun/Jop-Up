import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'models/module_profile.dart';
import 'providers/certificate_providers.dart';
import 'providers/introduction_providers.dart';
import 'providers/module_profile_providers.dart';
import 'providers/work_experience_providers.dart';
import 'providers/work_preference_providers.dart';
import 'widgets/resume_module.dart';

class ResumePage extends ConsumerWidget {
  const ResumePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final useMock = ref.watch(appConfigProvider).useMockAuth;
    if (useMock) {
      final preference = ref.watch(workPreferenceProvider).value;
      return _buildPage(
        context,
        ref,
        introduction: ref.watch(introductionProvider).value ?? '',
        certificates:
            ref
                .watch(certificateProvider)
                .value
                ?.map((item) => item.name)
                .toList(growable: false) ??
            const [],
        workExperiences:
            ref
                .watch(workExperienceProvider)
                .value
                ?.map((item) => '${item.details} ${item.periodLabel}')
                .toList(growable: false) ??
            const [],
        workPreferences: preference == null
            ? const []
            : [
                ...preference.workTimeCatalog
                    .where(
                      (item) =>
                          preference.selectedWorkTimeIds.contains(item.id),
                    )
                    .map((item) => item.details),
                ...preference.workConditionCatalog
                    .where(
                      (item) =>
                          preference.selectedWorkConditionIds.contains(item.id),
                    )
                    .map((item) => item.details),
              ],
      );
    }

    final profileState = ref.watch(moduleProfileProvider);
    return profileState.when(
      data: (profile) => _buildProfilePage(context, ref, profile),
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('내 소개 카드')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('내 소개 카드')),
        body: Center(
          child: FilledButton.tonal(
            onPressed: () => ref.invalidate(moduleProfileProvider),
            child: const Text('다시 시도'),
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePage(
    BuildContext context,
    WidgetRef ref,
    ModuleProfile profile,
  ) => _buildPage(
    context,
    ref,
    introduction: profile.introduction,
    certificates: profile.certificates
        .map((item) => item.name)
        .toList(growable: false),
    workExperiences: profile.workExperiences
        .map((item) => '${item.details} ${item.periodLabel}')
        .toList(growable: false),
    workPreferences: [
      ...profile.preferredWorkTimes.map((item) => item.details),
      ...profile.preferredWorkConditions.map((item) => item.details),
    ],
  );

  Widget _buildPage(
    BuildContext context,
    WidgetRef ref, {
    required String introduction,
    required List<String> certificates,
    required List<String> workExperiences,
    required List<String> workPreferences,
  }) {
    final workExperienceDetail = workExperiences.isEmpty
        ? '아직 등록된 경력이 없어요. 눌러서 추가해 보세요.'
        : workExperiences.join(' · ');

    final certificateDetail = certificates.isEmpty
        ? '지게차·조리사 같은 자격증이 있으면 등록해 보세요.'
        : certificates.join(' · ');

    final introductionDetail = introduction.isEmpty
        ? '구인자에게 보이는 짧은 소개예요. 안 쓰셔도 신청에 지장 없어요.'
        : introduction;
    final workPreferenceDetail = workPreferences.isEmpty
        ? '일할 수 있는 시간과 조건을 등록해 보세요.'
        : workPreferences.join(' · ');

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
            detail: workPreferenceDetail,
            onTap: () =>
                _openEditor(context, ref, AppRoutes.profileAvailability),
          ),
          ResumeModule(
            icon: Icons.work_outline,
            title: '해본 일',
            detail: workExperienceDetail,
            onTap: () =>
                _openEditor(context, ref, AppRoutes.profileWorkExperience),
          ),
          ResumeModule(
            icon: Icons.workspace_premium_outlined,
            title: '자격증 · 면허',
            detail: certificateDetail,
            onTap: () =>
                _openEditor(context, ref, AppRoutes.profileCertificate),
          ),
          ResumeModule(
            icon: Icons.edit_outlined,
            title: '나를 한 줄로',
            detail: introductionDetail,
            onTap: () =>
                _openEditor(context, ref, AppRoutes.profileIntroduction),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    String routeName,
  ) async {
    await Navigator.pushNamed(context, routeName);
    ref.invalidate(moduleProfileProvider);
  }
}
