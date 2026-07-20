import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'availability_page.dart';
import 'widgets/resume_module.dart';

class ResumePage extends StatelessWidget {
  const ResumePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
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
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const AvailabilityPage()),
          ),
        ),
        ResumeModule(
          icon: Icons.work_outline,
          title: '해본 일',
          detail: '제조업 생산관리 27년 · 창고 정리 · 매장 진열',
          onTap: () => showAppSnackBar(context, '경력 편집 화면은 다음 단계에서 제공돼요.'),
        ),
        ResumeModule(
          icon: Icons.workspace_premium_outlined,
          title: '자격증 · 면허',
          detail: '지게차·조리사 같은 자격증이 있으면 등록해 보세요.',
          onTap: () => showAppSnackBar(context, '자격증 등록 화면은 다음 단계에서 제공돼요.'),
        ),
        ResumeModule(
          icon: Icons.edit_outlined,
          title: '나를 한 줄로',
          detail: '고용주에게 보이는 짧은 소개예요. 안 쓰셔도 신청에 지장 없어요.',
          onTap: () => showAppSnackBar(context, '한 줄 소개 화면은 다음 단계에서 제공돼요.'),
        ),
      ],
    ),
  );
}
