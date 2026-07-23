import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_session.dart';
import 'job_posting_detail_page.dart';
import 'job_posting_form_page.dart';
import 'models/job_posting.dart';
import 'providers/employer_job_posting_providers.dart';
import 'widgets/job_posting_card.dart';

/// 고용주 로그인 후 첫 화면. `_RecruiterStartPage` 스텁을 대체하며
/// "내 공고" 목록을 보여주고 새 공고 작성 화면으로 진입하는 시작점 역할을 한다.
class EmployerHomePage extends ConsumerWidget {
  const EmployerHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postingsState = ref.watch(employerJobPostingListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('구인자 홈'),
        actions: [
          IconButton(
            tooltip: '로그아웃',
            onPressed: () => ref.read(authSessionProvider.notifier).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const JobPostingFormPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('공고 등록'),
      ),
      body: SafeArea(
        // 목록을 아래로 당기면 서버에서 다시 조회한다.
        // 빈 목록·에러 화면에서도 당길 수 있도록 when() 바깥을 감싼다.
        child: RefreshIndicator(
          onRefresh: () =>
              ref.read(employerJobPostingListProvider.notifier).refresh(),
          child: postingsState.when(
            data: (postings) => postings.isEmpty
                ? const _EmptyJobPostings()
                : _JobPostingList(postings: postings),
            loading: () => const _JobPostingsLoading(),
            error: (error, stackTrace) => _JobPostingsError(
              onRetry: () =>
                  ref.read(employerJobPostingListProvider.notifier).retry(),
            ),
          ),
        ),
      ),
    );
  }
}

class _JobPostingList extends StatelessWidget {
  const _JobPostingList({required this.postings});

  final List<JobPosting> postings;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
    children: [
      Text('내 공고', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 4),
      Text(
        '등록한 공고와 확정자 현황을 확인할 수 있어요.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 16),
      for (final posting in postings)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: JobPostingCard(
            posting: posting,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => JobPostingDetailPage(postingId: posting.id),
              ),
            ),
          ),
        ),
    ],
  );
}

class _JobPostingsLoading extends StatelessWidget {
  const _JobPostingsLoading();

  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator());
}

class _EmptyJobPostings extends StatelessWidget {
  const _EmptyJobPostings();

  @override
  Widget build(BuildContext context) => _PullToRefreshArea(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.campaign_outlined, size: 48, color: Colors.black26),
          const SizedBox(height: 16),
          Text(
            '아직 등록한 공고가 없어요',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            '오른쪽 아래 버튼으로 첫 공고를 등록해 보세요.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.5),
          ),
        ],
      ),
    ),
  );
}

class _JobPostingsError extends StatelessWidget {
  const _JobPostingsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _PullToRefreshArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('공고 목록을 불러오지 못했어요.'),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
      ],
    ),
  );
}

/// 내용이 화면보다 짧아도 당겨서 새로고침이 되도록 만드는 영역.
/// RefreshIndicator는 스크롤 가능한 자식이 있어야 제스처를 인식하는데,
/// 빈 목록·에러 화면은 Center라 스크롤이 없어 그냥은 당겨지지 않는다.
class _PullToRefreshArea extends StatelessWidget {
  const _PullToRefreshArea({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(child: child),
      ),
    ),
  );
}
