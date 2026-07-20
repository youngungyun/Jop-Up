import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import 'data/mock_jobs.dart';
import 'job_application_flow.dart';
import 'models/job.dart';
import 'widgets/job_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.openSchedule});

  final VoidCallback openSchedule;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  JobFilter _selectedFilter = JobFilter.all;

  @override
  Widget build(BuildContext context) {
    final visibleJobs = jobs.where(
      (job) => job.filters.contains(_selectedFilter),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        const Text(
          '7월 15일 수요일',
          style: TextStyle(color: blue, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          '김영희님, 오늘도\n좋은 일 찾아볼까요?',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 18),
        const _LocationCard(),
        const SizedBox(height: 16),
        _TodayScheduleCard(onOpenSchedule: widget.openSchedule),
        const SizedBox(height: 16),
        _VoiceSearchButton(
          onPressed: () => showVoiceSheet(
            context,
            () => setState(() => _selectedFilter = JobFilter.available),
          ),
        ),
        const SizedBox(height: 28),
        const SectionTitle(kicker: '내 동네 새 일자리', title: '지금 신청할 수 있어요'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: JobFilter.values
                .map(
                  (filter) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filter.label),
                      selected: _selectedFilter == filter,
                      onSelected: (_) =>
                          setState(() => _selectedFilter = filter),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        ...visibleJobs.map(
          (job) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: JobCard(job: job, onTap: () => showJobSheet(context, job)),
          ),
        ),
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard();

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => showAppSnackBar(context, '현재는 광산구 전체 일자리를 보고 있어요.'),
    child: Card(
      color: blueSoft,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.location_on, color: blue),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('일자리 지역', style: TextStyle(fontSize: 12, color: muted)),
                  Text(
                    '광주광역시 광산구',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.blueGrey.shade700),
          ],
        ),
      ),
    ),
  );
}

class _TodayScheduleCard extends StatelessWidget {
  const _TodayScheduleCard({required this.onOpenSchedule});

  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) => Card(
    color: blue,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '오늘 예정된 일',
                style: TextStyle(color: blueSoft, fontWeight: FontWeight.w700),
              ),
              StatusChip('확정'),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            '오후 2시까지 가면 돼요',
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92,
                child: Text(
                  '오후 2:00\n3시간',
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
              ),
              Expanded(
                child: Text(
                  '송정동 반찬가게 포장 보조\n집에서 버스로 약 18분',
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onOpenSchedule,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.directions_bus_outlined),
            label: const Text(
              '출근 정보 미리 보기',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
  );
}

class _VoiceSearchButton extends StatelessWidget {
  const _VoiceSearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFFFFDAD2),
      foregroundColor: const Color(0xFF7A271A),
      padding: const EdgeInsets.all(16),
      alignment: Alignment.centerLeft,
    ),
    icon: const CircleAvatar(
      backgroundColor: Color(0xFFA53B2A),
      foregroundColor: Colors.white,
      child: Icon(Icons.mic),
    ),
    label: const Padding(
      padding: EdgeInsets.only(left: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '말로 일자리 찾아보기',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
          ),
          Text('“내일 오전에 가까운 일 찾아줘”', style: TextStyle(fontSize: 13)),
        ],
      ),
    ),
  );
}
