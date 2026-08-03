import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/job.dart';

class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, required this.onTap});

  final Job job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSizing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 날짜·지역을 왼쪽에, '자세히 보기'를 오른쪽 상단에 둔다.
            // 시니어가 상세로 가는 길을 눈에 띄는 위치에서 먼저 보게 하고,
            // 아래는 남은 자리 안내에 집중한다.
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${job.day}  ·  ${job.district}',
                    style: const TextStyle(
                      color: blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '자세히 보기',
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                    Icon(Icons.chevron_right, size: 18, color: muted),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(job.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(job.time),
            const Divider(height: 26),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // 금액을 키운 만큼 좁은 화면(320px)에서 오른쪽 정보와 부딪힌다.
                // 남는 폭만 쓰도록 두고, 모자라면 줄바꿈하게 한다.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      job.pay,
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // 시니어가 남은 자리를 한눈에 읽도록 금액 다음으로 키운다.
                    // 색으로 급함을 알린다(0자리 파랑·20%↓ 빨강·20%↑ 초록).
                    Text(
                      job.remainingSlotsLabel,
                      style: TextStyle(
                        color: switch (job.slotUrgency) {
                          JobSlotUrgency.none => blue,
                          JobSlotUrgency.scarce => const Color(0xFFA53B2A),
                          JobSlotUrgency.plenty => const Color(0xFF2E7D32),
                        },
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (job.isWaitlistOnly) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0EADF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '대기 신청 가능',
                          style: TextStyle(
                            color: Color(0xFF315D3A),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
