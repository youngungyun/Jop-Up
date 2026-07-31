import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_router.dart';
import '../../core/theme/app_theme.dart';
import 'job_application_flow.dart';
import 'models/job.dart';
import 'providers/job_providers.dart';
import 'widgets/job_card.dart';

/// 떠 있는 음성 검색 버튼을 테스트에서 찾기 위한 키.
/// 버튼에 글자가 없어 문구로는 집을 수 없다.
const voiceSearchButtonKey = ValueKey('home-voice-search');

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedFilter = ref.watch(jobFilterProvider);
    final jobsState = ref.watch(jobListProvider);

    // 홈은 공고 목록만 보여준다. 인사말·지역·오늘 일정 카드를 두면 첫 화면이
    // 전부 그것들로 차서 정작 공고를 보려면 두 번 스크롤해야 했다.
    // 음성 검색은 목록을 밀어내지 않도록 목록 위에 떠 있는 버튼으로 뺐다.
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          // 목록을 아래로 당기면 서버에서 다시 조회한다.
          // 다른 사용자가 공고를 올리거나 취소해도 화면이 낡은 채로 남지 않도록.
          RefreshIndicator(
            onRefresh: () => ref.read(jobListProvider.notifier).refresh(),
            child: ListView(
              // 내용이 짧아도 당길 수 있도록.
              physics: const AlwaysScrollableScrollPhysics(),
              // 아래 여백은 떠 있는 음성 버튼이 마지막 카드를 가리지 않을 만큼.
              padding: AppSizing.pagePaddingFloating,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: JobFilter.values
                        .map(
                          (filter) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(filter.label),
                              selected: selectedFilter == filter,
                              backgroundColor: paper,
                              selectedColor: blueSoft,
                              labelStyle: const TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w700,
                              ),
                              side: BorderSide(
                                color: selectedFilter == filter
                                    ? blue
                                    : const Color(0xFFC5C6D0),
                              ),
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              onSelected: (_) => ref
                                  .read(jobFilterProvider.notifier)
                                  .select(filter),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: AppSizing.itemGap),
                ...jobsState.when(
                  data: (jobs) => jobs.isEmpty
                      ? [
                          _EmptyJobs(
                            isFiltered: selectedFilter != JobFilter.all,
                            onResetFilter: () => ref
                                .read(jobFilterProvider.notifier)
                                .select(JobFilter.all),
                            onRegisterInterestDistrict: () =>
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.profileInterestDistricts,
                                ),
                          ),
                        ]
                      : [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              '${jobs.length}개의 일자리를 찾았어요',
                              style: const TextStyle(
                                color: muted,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          ...jobs.map(
                            (job) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSizing.itemGap,
                              ),
                              child: JobCard(
                                job: job,
                                onTap: () => showJobSheet(context, job),
                              ),
                            ),
                          ),
                        ],
                  loading: () => const [_JobsLoading()],
                  error: (error, stackTrace) => [
                    _JobsError(
                      onRetry: () => ref.read(jobListProvider.notifier).retry(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _DraggableVoiceButton(
            area: Size(constraints.maxWidth, constraints.maxHeight),
            onPressed: () => showVoiceSheet(
              context,
              () => ref
                  .read(jobFilterProvider.notifier)
                  .select(JobFilter.available),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobsLoading extends StatelessWidget {
  const _JobsLoading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 32),
    child: Center(child: CircularProgressIndicator()),
  );
}

class _EmptyJobs extends StatelessWidget {
  const _EmptyJobs({
    required this.isFiltered,
    required this.onResetFilter,
    required this.onRegisterInterestDistrict,
  });

  final bool isFiltered;
  final VoidCallback onResetFilter;
  final VoidCallback onRegisterInterestDistrict;

  @override
  Widget build(BuildContext context) {
    if (isFiltered) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(Icons.search_off, size: 48, color: Colors.black26),
            const SizedBox(height: 16),
            Text(
              '선택한 기준에 맞는 공고가 없어요',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              '조건을 바꾸거나 전체 일자리를 확인해 보세요.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: onResetFilter,
              child: const Text('조건 초기화'),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(
            Icons.assignment_late_outlined,
            size: 48,
            color: Colors.black26,
          ),
          const SizedBox(height: 16),
          Text(
            '아직 등록된 공고가 없어요',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            '관심 지역을 등록하면 해당 지역의 모집 중 공고를\n여기에서 한 번에 확인할 수 있어요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 20),
          FilledButton.tonalIcon(
            onPressed: onRegisterInterestDistrict,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('관심 지역 등록하기'),
          ),
        ],
      ),
    );
  }
}

class _JobsError extends StatelessWidget {
  const _JobsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        const Text('일자리를 불러오지 못했어요.'),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

/// 목록 위에 떠 있는 음성 검색 버튼.
///
/// 어디에 고정하든 공고 카드 일부를 가리게 되므로, 사용자가 직접 끌어서
/// 비켜 놓을 수 있게 했다.
class _DraggableVoiceButton extends StatefulWidget {
  const _DraggableVoiceButton({required this.area, required this.onPressed});

  /// 버튼이 움직일 수 있는 범위(홈 화면 크기).
  final Size area;
  final VoidCallback onPressed;

  @override
  State<_DraggableVoiceButton> createState() => _DraggableVoiceButtonState();
}

class _DraggableVoiceButtonState extends State<_DraggableVoiceButton> {
  static const _diameter = 64.0;
  static const _margin = 20.0;

  /// null이면 아직 사용자가 옮기지 않았다는 뜻이라 기본 위치(우하단)에 둔다.
  Offset? _position;

  @override
  Widget build(BuildContext context) {
    // 화면이 좁아지거나 회전해도 버튼이 밖으로 나가지 않도록 매번 다시 가둔다.
    final maxX = math.max(_margin, widget.area.width - _diameter - _margin);
    final maxY = math.max(_margin, widget.area.height - _diameter - _margin);
    final position = _clamp(_position ?? Offset(maxX, maxY), maxX, maxY);

    return Positioned(
      left: position.dx,
      top: position.dy,
      child: Semantics(
        button: true,
        label: '말로 일자리 찾아보기',
        child: GestureDetector(
          key: voiceSearchButtonKey,
          // 버튼이 포인터를 삼켜야 드래그가 뒤쪽 목록 스크롤로 새지 않는다.
          behavior: HitTestBehavior.opaque,
          // 한 프레임에 이동 이벤트가 여러 번 올 수 있다. build가 계산한
          // position에 더하면 그 프레임의 마지막 delta만 남으므로,
          // 반드시 직전 상태값에 누적한다.
          onPanUpdate: (details) => setState(() {
            final current = _position ?? Offset(maxX, maxY);
            _position = _clamp(current + details.delta, maxX, maxY);
          }),
          child: Material(
            color: const Color(0xFFA53B2A),
            shape: const CircleBorder(),
            elevation: 6,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onPressed,
              child: const SizedBox(
                width: _diameter,
                height: _diameter,
                child: Center(
                  child: Icon(Icons.mic, color: Colors.white, size: 30),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Offset _clamp(Offset value, double maxX, double maxY) =>
      Offset(value.dx.clamp(_margin, maxX), value.dy.clamp(_margin, maxY));
}
