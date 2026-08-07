import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/common_widgets.dart';
import '../job_application_flow.dart';
import '../job_eligibility.dart';
import '../models/job.dart';
import '../providers/job_application_providers.dart';
import 'slot_urgency_color.dart';

class JobCard extends ConsumerWidget {
  const JobCard({super.key, required this.job, required this.onTap});

  final Job job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 상세('자세히 보기')의 신청 버튼과 같은 상태를 공유한다. 목록·상세 어디서
    // 신청하든 activeJobApplicationsProvider가 바뀌어 두 버튼이 함께 비활성화된다.
    final alreadyApplied = ref.watch(
      activeJobApplicationsProvider.select(
        (applications) => applications.containsKey(job.id),
      ),
    );
    // 내 자격증·신뢰 점수로 이 공고에 신청할 수 있는지. 조건이 없는 공고는
    // 여기서 자격증/신뢰 점수 Provider를 구독하지 않는다.
    final eligibility = evaluateJobEligibility(ref, job);
    final blockedByRequirement = !alreadyApplied && !eligibility.meets;
    return Card(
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
              WordWrapText(
                job.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              WordWrapText(job.time),
              const Divider(height: 26),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // 금액을 키운 만큼 좁은 화면(320px)에서 오른쪽 정보와 부딪힌다.
                  // 남는 폭만 쓰도록 두고, 모자라면 줄바꿈하게 한다.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 숫자만 있으면 시급인지 총액인지 읽는 사람이 알 수 없다.
                        // 공고의 pay는 근무를 마쳤을 때 받는 총액이므로 그렇게 밝힌다.
                        Text(
                          '총 지급액',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        FittedBox(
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
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // 시니어가 남은 자리를 한눈에 읽도록 금액 다음으로 키운다.
                  // 색으로 급함을 알린다(0자리 파랑·20%↓ 빨강·20%↑ 초록).
                  //
                  // 다만 자리가 다 차면 '2자리 남음'(5자)이 '대기 신청 가능'(7자)이
                  // 되어 같은 크기로는 금액만큼 넓어진다. 서두를 일이 없는 상태라
                  // 강조도 덜 필요하므로 한 단계 줄인다.
                  Text(
                    job.remainingSlotsLabel,
                    style: TextStyle(
                      color: job.slotUrgency.color,
                      fontSize: job.isWaitlistOnly ? 16 : 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // 상세를 열지 않고 목록에서 바로 신청하는 버튼. 상세 시트의 신청
              // 버튼과 문구·상태가 같다(같은 provider를 보므로 한쪽에서 신청하면
              // 양쪽 다 '이미 신청한 공고예요'로 비활성화된다).
              //
              // 버튼이 카드 전체 InkWell 안에 있지만, 버튼이 탭을 먼저 가져가므로
              // 신청 탭이 상세 열기로 새지 않는다.
              // 신청 조건(자격증·신뢰 점수)을 못 갖췄으면 무엇이 모자란지 먼저
              // 알려주고, 아래 버튼은 비활성으로 둔다.
              if (blockedByRequirement && eligibility.reason != null) ...[
                WordWrapText(
                  eligibility.reason!,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: warn,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: (alreadyApplied || blockedByRequirement)
                      ? null
                      : () => showApplyConfirm(context, job),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 52),
                    textStyle: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(
                    alreadyApplied
                        ? '이미 신청한 공고예요'
                        : blockedByRequirement
                        ? '신청 조건 미충족'
                        : job.applicationButtonLabel,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
