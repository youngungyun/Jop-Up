import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../address/providers/interest_district_providers.dart';
import '../survey/survey_pending_page.dart';
import 'models/profile_tutorial_step.dart';
import 'providers/certificate_providers.dart';
import 'providers/introduction_providers.dart';
import 'providers/member_metrics_providers.dart';
import 'providers/profile_providers.dart';
import 'providers/profile_tutorial_providers.dart';
import 'providers/work_experience_providers.dart';
import 'providers/work_preference_providers.dart';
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
    // 이름을 아직 못 불러왔으면 인사말은 '내 정보'로 두고, 아바타는 글자 대신
    // 사람 아이콘을 보여 준다(빈 원이 뜨지 않도록).
    final profileName = ref.watch(profileProvider).value?.name ?? '';
    final name = profileName.isEmpty ? '내 정보' : profileName;
    final nameInitial = profileName.isEmpty ? '' : profileName.characters.first;

    // 세부 항목은 한 줄로 합치지 않고 목록으로 넘긴다. ProfileModule이 항목마다
    // 줄을 나눠 표시하므로, 등록한 항목이 늘어나도 글이 이어 붙지 않는다.
    final certificates = ref.watch(certificateProvider).value ?? [];
    final certificateDetails = certificates.isEmpty
        ? const ['등록된 자격증이 없어요']
        : certificates.map((c) => c.name).toList(growable: false);

    final workExperiences = ref.watch(workExperienceProvider).value ?? [];
    final workExperienceDetails = workExperiences.isEmpty
        ? const ['등록된 경력이 없어요']
        : workExperiences
              .map((e) => '${e.details} ${e.periodLabel}')
              .toList(growable: false);

    final introduction = ref.watch(introductionProvider).value ?? '';

    // 고른 시간대와 근무 조건을 한 카드에 함께 보여 준다. 카탈로그에서 고른
    // 항목만 추려야 하므로 선택 ID로 카탈로그를 되짚는다.
    final workPreference = ref.watch(workPreferenceProvider);
    final workPreferenceDetails = workPreference.when(
      data: (preference) {
        final selected = [
          ...preference.workTimeCatalog.where(
            (option) => preference.selectedWorkTimeIds.contains(option.id),
          ),
          ...preference.workConditionCatalog.where(
            (option) => preference.selectedWorkConditionIds.contains(option.id),
          ),
        ].map((option) => option.details).toList(growable: false);

        return selected.isEmpty ? const ['가능한 시간을 등록해 주세요'] : selected;
      },
      loading: () => const ['가능한 시간을 불러오는 중...'],
      error: (error, stackTrace) => const ['가능한 시간을 확인하지 못했어요'],
    );

    final interestDistricts = ref.watch(interestDistrictListProvider);
    final interestDistrictDetails = interestDistricts.when(
      data: (districts) => districts.isEmpty
          ? const ['관심 지역을 등록하세요']
          : districts.map((district) => district.label).toList(growable: false),
      loading: () => const ['관심 지역을 불러오는 중...'],
      error: (error, stackTrace) => const ['관심 지역을 확인하지 못했어요'],
    );

    final trustScore = ref.watch(trustScoreProvider);
    final walletBalance = ref.watch(walletBalanceProvider);

    // 숫자 자리에 오류 문구를 길게 넣으면 세 칸이 무너지므로 '-'로 줄인다.
    final workCount = ref.watch(workCountSummaryProvider);
    final workCountLabel = workCount.value?.workCountLabel ?? '-';
    final completionRateLabel = workCount.value?.completionRateLabel ?? '-';

    // 안내가 떠 있는 동안에는 목록 아래에 여백을 더한다. 짚어 주는 항목을
    // 화면 위쪽까지 굴려 올려야 그 아래에 말풍선이 들어간다.
    final tutorialVisible = ref.watch(
      profileTutorialProvider.select((state) => state.isVisible),
    );

    return RefreshIndicator(
      // 퇴근 정산으로 보유 금액이 바뀌어도 화면이 살아 있으면(autoDispose 미해제)
      // 재로그인 전까지 갱신되지 않았다. 당겨서 새로고침으로 즉시 다시 불러온다.
      onRefresh: () async {
        ref.invalidate(walletBalanceProvider);
        ref.invalidate(trustScoreProvider);
        ref.invalidate(workCountSummaryProvider);
        await Future.wait([
          ref.read(walletBalanceProvider.future),
          ref.read(trustScoreProvider.future),
          ref.read(workCountSummaryProvider.future),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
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
            CircleAvatar(
              radius: 30,
              backgroundColor: blue,
              child: nameInitial.isEmpty
                  ? const Icon(Icons.person, color: Colors.white, size: 30)
                  : Text(
                      nameInitial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$name님',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: '프로필 수정',
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.profileEdit),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Metric('일한 횟수', workCountLabel),
                Metric('근무 완료', completionRateLabel),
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '나의 신뢰도',
                      style: TextStyle(
                        color: blue,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      trustScore.value?.label ?? '확인 중',
                      style: TextStyle(
                        color: blue,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                Text(
                  '약속을 잘 지키고 있어요',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: trustScore.value?.progress ?? 0,
                  minHeight: 10,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                const SizedBox(height: 8),
                Text(
                  trustScore.hasError
                      ? '신뢰 점수를 확인하지 못했어요.'
                      : '근무 기록을 바탕으로 계산된 점수예요.',
                ),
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
              // 보유 금액 카드의 내용은 오른쪽으로 정렬한다.
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  '잡업 머니 · 현재 보유 금액',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Text(
                  walletBalance.value?.label ??
                      (walletBalance.hasError ? '확인하지 못했어요' : '불러오는 중...'),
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
        const SectionTitle(kicker: '근무 후', title: '평가'),
        const SizedBox(height: 10),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.rate_review_outlined, color: blue),
            title: const Text('평가 대기'),
            subtitle: const Text('완료한 근무의 상호 평가를 남겨요'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SurveyPendingPage(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const SectionTitle(kicker: '일자리 맞춤 정보', title: '내 경험과 선호'),
        const SizedBox(height: 10),
        ProfileModule(
          icon: Icons.location_on_outlined,
          title: '관심 지역',
          details: interestDistrictDetails,
          incomplete: interestDistricts.value?.isEmpty ?? true,
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.certificate],
          icon: Icons.badge_outlined,
          title: '자격증·면허',
          details: certificateDetails,
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.workExperience],
          icon: Icons.work_outline,
          title: '일해 본 경험',
          details: workExperienceDetails,
        ),
        ProfileModule(
          spotlightKey: _tutorialKeys[ProfileTutorialStep.availability],
          icon: Icons.schedule,
          title: '가능한 시간',
          details: workPreferenceDetails,
        ),
        ProfileModule(
          icon: Icons.edit_note,
          title: '한 줄 소개',
          details: [introduction.isEmpty ? '간단한 소개를 추가해 주세요' : introduction],
          incomplete: introduction.isEmpty,
          // 편집 화면을 거치지 않고 카드에서 바로 고칠 수 있게 한다.
          onTap: () =>
              Navigator.pushNamed(context, AppRoutes.profileIntroduction),
        ),
        ],
      ),
    );
  }
}
