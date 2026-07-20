import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'resume_page.dart';
import 'widgets/profile_module.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
                Text('김영희님', style: Theme.of(context).textTheme.headlineMedium),
                const Text('광주광역시 광산구 · 본인 확인 완료'),
              ],
            ),
          ),
          TextButton(
            onPressed: () => showAppSnackBar(context, '기본 정보 수정 화면으로 이동합니다.'),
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
              const Text(
                '486,000원',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () =>
                    showAppSnackBar(context, '근무별 지급 금액을 볼 수 있어요.'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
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
        icon: Icons.badge_outlined,
        title: '자격증·면허',
        detail: '운전면허 · 한식조리기능사',
        action: () => showAppSnackBar(context, '자격 정보를 확인했어요.'),
      ),
      ProfileModule(
        icon: Icons.work_outline,
        title: '일해 본 경험',
        detail: '마트 진열 3년 · 식품 포장 2년',
        action: () => showAppSnackBar(context, '경력 정보를 확인했어요.'),
      ),
      ProfileModule(
        icon: Icons.schedule,
        title: '가능한 시간',
        detail: '평일 오전 · 포장·정리 선호',
        action: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const ResumePage()),
        ),
      ),
      ProfileModule(
        icon: Icons.edit_note,
        title: '한 줄 소개',
        detail: '간단한 소개를 추가해 주세요',
        action: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const ResumePage()),
        ),
        incomplete: true,
      ),
    ],
  );
}
