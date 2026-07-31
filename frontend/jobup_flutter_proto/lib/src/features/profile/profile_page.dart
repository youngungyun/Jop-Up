import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../settlement/providers/settlement_providers.dart';
import '../address/providers/interest_district_providers.dart';
import 'models/profile_tutorial_step.dart';
import 'providers/certificate_providers.dart';
import 'providers/profile_providers.dart';
import 'providers/profile_tutorial_providers.dart';
import 'providers/work_experience_providers.dart';
import 'widgets/profile_module.dart';
import 'widgets/profile_tutorial_overlay.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  // 안내가 짚어 줄 카드마다 키를 하나씩. 화면이 다시 그려져도 같은 카드를
  // 가리켜야 하므로 State가 들고 있는다.
  final _tutorialKeys = {
    for (final step in ProfileTutorialStep.values) step: GlobalKey(),
  };

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        _buildProfileList(context),
        ProfileTutorialOverlay(targetKeys: _tutorialKeys),
      ],
    );
  }

  Widget _buildProfileList(BuildContext context) {
    final name = ref.watch(profileProvider).value?.name ?? '내 정보';

    final certificates = ref.watch(certificateProvider).value ?? [];
    final certificateDetail = certificates.isEmpty
        ? '등록된 자격증이 없어요'
        : certificates.map((c) => c.name).join(' · ');

    final workExperiences = ref.watch(workExperienceProvider).value ?? [];
    final workExperienceDetail = workExperiences.isEmpty
        ? '등록된 경력이 없어요'
        : workExperiences.map((e) => '${e.title} ${e.period}').join(' · ');

    final introduction = ref.watch(profileProvider).value?.introduction ?? '';
    final interestDistricts = ref.watch(interestDistrictListProvider);
    final interestDistrictDetail = interestDistricts.when(
      data: (districts) => districts.isEmpty
          ? '관심 지역을 등록해 주세요'
          : districts.map((district) => district.label).join(' · '),
      loading: () => '관심 지역을 불러오는 중...',
      error: (error, stackTrace) => '관심 지역을 확인하지 못했어요',
    );

    // 프로필의 "잡업 머니" 총액은 정산 내역 화면과 같은 provider에서 가져온다 —
    // 두 화면이 서로 다른 숫자를 보여주는 일이 없도록 소스를 하나로 둔다.
    final settlementSummary = ref.watch(settlementSummaryProvider).value;

    // 안내가 떠 있는 동안에는 목록 아래에 여백을 더한다. 짚어 주는 항목을
    // 화면 위쪽까지 굴려 올려야 그 아래에 말풍선이 들어간다.
    final tutorialVisible = ref.watch(
      profileTutorialProvider.select((state) => state.isVisible),
    );

    return ListView(
      padding: AppSizing.pagePadding.add(
        EdgeInsets.only(
          bottom: tutorialVisible ? profileTutorialListBottomPadding : 0,
        ),
      ),
      children: [
        const Text(
          '내 정보',
          style: TextStyle(color: blue, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const CircleAvatar(
              radius: 30,
              backgroundColor: blue,
              child: Text(
                '김',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$name님',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Text('광주광역시 광산구 · 본인 확인 완료'),
                ],
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.profileEdit),
              child: const Text('수정'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Card(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Metric('일한 횟수', '12번'),
                Metric('근무 완료', '100%'),
                Metric('다시 함께', '11곳'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '나의 신뢰도',
                  style: TextStyle(color: blue, fontWeight: FontWeight.w800),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '약속을 잘 지키고 있어요',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const Text(
                      '92점',
                      style: TextStyle(
                        color: blue,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const LinearProgressIndicator(
                  value: .92,
                  minHeight: 10,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                const SizedBox(height: 8),
                const Text('최근 12번의 근무를 모두 완료했어요.'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          color: const Color(0xFF303449),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '잡업 머니 · 지금까지 모은 돈',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Text(
                  settlementSummary?.totalPaidAmountLabel ?? '불러오는 중...',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.settlementHistory),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('정산 내역 보기'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle(kicker: '일자리 맞춤 정보', title: '내 경험과 선호'),
        const SizedBox(height: 10),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.interestDistrict],
          icon: Icons.location_on_outlined,
          title: '관심 지역',
          detail: interestDistrictDetail,
          action: () =>
              Navigator.pushNamed(context, AppRoutes.profileInterestDistricts),
          incomplete: interestDistricts.value?.isEmpty ?? true,
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.certificate],
          icon: Icons.badge_outlined,
          title: '자격증·면허',
          detail: certificateDetail,
          action: () =>
              Navigator.pushNamed(context, AppRoutes.profileCertificate),
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.workExperience],
          icon: Icons.work_outline,
          title: '일해 본 경험',
          detail: workExperienceDetail,
          action: () =>
              Navigator.pushNamed(context, AppRoutes.profileWorkExperience),
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.availability],
          icon: Icons.schedule,
          title: '가능한 시간',
          detail: '평일 오전 · 포장·정리 선호',
          action: () =>
              Navigator.pushNamed(context, AppRoutes.profileAvailability),
        ),
        ProfileModule(
          icon: Icons.edit_note,
          title: '한 줄 소개',
          detail: introduction.isEmpty ? '간단한 소개를 추가해 주세요' : introduction,
          action: () =>
              Navigator.pushNamed(context, AppRoutes.profileIntroduction),
          incomplete: introduction.isEmpty,
        ),
      ],
    );
  }
}
