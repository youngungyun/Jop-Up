import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'models/job.dart';

Future<void> showVoiceSheet(
  BuildContext context,
  VoidCallback applyFilter,
) async {
  var listening = false;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '일자리 도우미',
                style: TextStyle(color: blue, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              Text(
                '어떤 일을 찾으세요?',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              const Text('편하게 말씀하거나, 아래 문장을 눌러도 돼요.'),
              const SizedBox(height: 14),
              ...[
                '내일 오전에 3시간 일하고 싶어요',
                '집에서 가까운 포장 일을 찾아줘',
                '제가 신청할 수 있는 일만 보여줘',
              ].map(
                (text) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      applyFilter();
                    },
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(text),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => setSheetState(() => listening = !listening),
                icon: Icon(listening ? Icons.graphic_eq : Icons.mic),
                label: Text(listening ? '듣고 있어요…' : '눌러서 말하기'),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  '말씀하신 내용은 일자리를 찾는 데만 사용해요.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showJobSheet(BuildContext context, Job job) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '신청하면 바로 확정',
              style: TextStyle(color: blue, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(job.title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 18),
            InfoRow('언제', job.time),
            InfoRow('어디서', '${job.place}\n집에서 ${job.distance}'),
            InfoRow('할 일', job.task),
            InfoRow('받는 돈', '${job.pay}\n퇴근 확인 후 바로 지급'),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFE0EADF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF315D3A)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '김영희님은 신청할 수 있어요\n필요한 조건을 모두 갖췄어요.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(context);
                showApplyConfirm(context, job);
              },
              child: const Text('이 일 신청하기'),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                '신청과 동시에 근무가 확정돼요.',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showApplyConfirm(BuildContext context, Job job) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ActionPage(
        title: '이 일자리를 신청할까요?',
        subtitle: '신청하면 바로 확정됩니다.\n따로 연락을 기다릴 필요가 없어요.',
        job: job,
        notice: '근무 직전에 취소하거나 나오지 않으면 활동 점수가 깎여 다음 신청이 제한될 수 있어요.',
        action: '신청하고 확정하기',
        onAction: (pageContext) => Navigator.of(pageContext).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => SuccessPage(job: job)),
        ),
      ),
    ),
  );
}

class ActionPage extends StatelessWidget {
  const ActionPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.job,
    required this.notice,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final Job job;
  final String notice;
  final String action;
  final void Function(BuildContext) onAction;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('신청 전 확인')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(subtitle, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          SummaryCard(job),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFFDAD2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '꼭 알아두세요\n$notice',
              style: const TextStyle(height: 1.5),
            ),
          ),
          const Spacer(),
          FilledButton(onPressed: () => onAction(context), child: Text(action)),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('돌아가기'),
          ),
        ],
      ),
    ),
  );
}

class SuccessPage extends StatelessWidget {
  const SuccessPage({super.key, required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: false),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Spacer(),
          const CircleAvatar(
            radius: 42,
            backgroundColor: blue,
            child: Icon(Icons.check, size: 48, color: Colors.white),
          ),
          const SizedBox(height: 20),
          Text('근무가 확정됐어요!', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
            '이제 시간에 맞춰 가시기만 하면 돼요.\n시작 전에 다시 알려드릴게요.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SummaryCard(job),
          const Spacer(),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('홈으로 돌아가기'),
          ),
          const SizedBox(height: 12),
        ],
      ),
    ),
  );
}

class SummaryCard extends StatelessWidget {
  const SummaryCard(this.job, {super.key});

  final Job job;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(job.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 9),
          Text(
            '${job.day} · ${job.time}\n${job.place}\n${job.pay} — 퇴근 확인 즉시 지급',
          ),
        ],
      ),
    ),
  );
}
