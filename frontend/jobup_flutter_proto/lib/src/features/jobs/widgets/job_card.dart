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
            Text(
              '${job.day}  ·  ${job.district}',
              style: const TextStyle(
                color: blue,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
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
                    Text(
                      job.remainingSlotsLabel,
                      style: TextStyle(
                        color: job.remainingSlots == 1
                            ? const Color(0xFFA53B2A)
                            : blue,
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
                    const SizedBox(height: 4),
                    const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '자세히 보기',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                        Icon(Icons.chevron_right, size: 17, color: muted),
                      ],
                    ),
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
