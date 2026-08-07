import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../../schedule/providers/schedule_providers.dart';
import '../data/http_waitlist_preview_repository.dart';
import '../data/waitlist_preview_repository.dart';
import '../models/waitlist_preview.dart';
import 'active_job_applications_provider.dart';

/// 승계 제안에 대한 응답 기록 — 공고 id 기준의 공유 상태.
/// 수락·거절은 초록 띠(시트)와 알림 카드 두 표면에서 일어나지만 API 호출은
/// 모두 WaitlistPreviewsController를 지나므로 여기서 기록하면 전 표면이 공유한다.
enum OfferResponse { accepted, declined }

final offerResponsesProvider =
    NotifierProvider<OfferResponsesController, Map<String, OfferResponse>>(
      OfferResponsesController.new,
      name: 'offerResponsesProvider',
    );

class OfferResponsesController extends Notifier<Map<String, OfferResponse>> {
  @override
  Map<String, OfferResponse> build() => const {};

  void record(String jobPostId, OfferResponse response) {
    state = {...state, jobPostId: response};
  }
}

final waitlistPreviewRepositoryProvider = Provider<WaitlistPreviewRepository>((
  ref,
) {
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  if (memberId == null) {
    throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
  }
  return HttpWaitlistPreviewRepository(
    apiClient: ref.watch(apiClientProvider),
    memberId: memberId,
  );
}, name: 'waitlistPreviewRepositoryProvider');

/// 대기 중인 신청 전부. 근무일이 빠른 순으로 정렬해서 내려준다.
///
/// 화면이 좌우로 넘겨 보는 형태라 순서가 매번 같아야 한다. 서버 응답 순서를
/// 그대로 쓰면 새로고침할 때마다 카드가 뒤바뀔 수 있다.
final waitlistPreviewsProvider =
    AsyncNotifierProvider<WaitlistPreviewsController, List<WaitlistPreview>>(
      WaitlistPreviewsController.new,
      name: 'waitlistPreviewsProvider',
    );

class WaitlistPreviewsController extends AsyncNotifier<List<WaitlistPreview>> {
  bool _isAccepting = false;

  @override
  Future<List<WaitlistPreview>> build() async {
    final repository = ref.watch(waitlistPreviewRepositoryProvider);
    final previews = await repository.getWaitlistPreviews();
    final applications = ref.read(activeJobApplicationsProvider.notifier);
    for (final preview in previews) {
      final jobPostId = preview.jobPostId;
      if (jobPostId != null) {
        applications.record(jobId: jobPostId, applicationId: preview.id);
      }
    }
    return _sortedByWorkDate(previews);
  }

  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }

  Future<bool> acceptOffer(String id) async {
    final current = state.value;
    if (_isAccepting || current == null) return false;

    final target = current.where((preview) => preview.id == id).firstOrNull;
    if (target == null || !target.canAccept) return false;

    _isAccepting = true;
    try {
      final repository = ref.read(waitlistPreviewRepositoryProvider);
      await repository.acceptOffer(id);
      final jobPostId = target.jobPostId;
      if (jobPostId != null) {
        ref
            .read(activeJobApplicationsProvider.notifier)
            .record(jobId: jobPostId, applicationId: target.id);
        ref
            .read(offerResponsesProvider.notifier)
            .record(jobPostId, OfferResponse.accepted);
      }
      state = AsyncData(
        List.unmodifiable(current.where((preview) => preview.id != id)),
      );
      // 수락 = 확정 — 일정 탭이 낡은 캐시를 보지 않게 무효화 (프레임 끝난 뒤로 미룸)
      final container = ref.container;
      Future<void>.delayed(
        Duration.zero,
        () => container.invalidate(confirmedSchedulesProvider),
      );
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    } finally {
      _isAccepting = false;
    }
  }

  /// 대기 중인 신청을 스스로 취소한다. 대기중·수락가능 어느 상태든 가능.
  Future<bool> cancel(String id) async {
    final current = state.value;
    if (_isAccepting || current == null) return false;

    final target = current.where((preview) => preview.id == id).firstOrNull;
    if (target == null) return false;

    _isAccepting = true;
    try {
      final repository = ref.read(waitlistPreviewRepositoryProvider);
      await repository.cancelWaitlist(id);
      ref.read(activeJobApplicationsProvider.notifier).removeByApplicationId(id);
      state = AsyncData(
        List.unmodifiable(current.where((preview) => preview.id != id)),
      );
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    } finally {
      _isAccepting = false;
    }
  }

  Future<bool> rejectOffer(String id) async {
    final current = state.value;
    if (_isAccepting || current == null) return false;

    final target = current.where((preview) => preview.id == id).firstOrNull;
    if (target == null || !target.canAccept) return false;

    _isAccepting = true;
    try {
      final repository = ref.read(waitlistPreviewRepositoryProvider);
      await repository.rejectOffer(id);
      ref
          .read(activeJobApplicationsProvider.notifier)
          .removeByApplicationId(id);
      final jobPostId = target.jobPostId;
      if (jobPostId != null) {
        ref
            .read(offerResponsesProvider.notifier)
            .record(jobPostId, OfferResponse.declined);
      }
      state = AsyncData(
        List.unmodifiable(current.where((preview) => preview.id != id)),
      );
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      return false;
    } finally {
      _isAccepting = false;
    }
  }
}

/// 근무일이 빠른 순. 날짜를 모르는 항목은 뒤로 보낸다.
List<WaitlistPreview> _sortedByWorkDate(List<WaitlistPreview> previews) {
  final sorted = [...previews]
    ..sort((a, b) {
      final left = a.startAt;
      final right = b.startAt;
      if (left == null && right == null) return 0;
      if (left == null) return 1;
      if (right == null) return -1;
      return left.compareTo(right);
    });
  return List.unmodifiable(sorted);
}

/// 띠가 대표로 내세울 한 건.
///
/// 자리가 난 신청을 먼저 고른다. 수락 창이 짧아서, 근무일이 늦더라도 지금
/// 처리해야 하는 쪽이 우선이다. 그다음은 근무일이 빠른 순.
WaitlistPreview? mostUrgentWaitlist(List<WaitlistPreview> previews) {
  if (previews.isEmpty) return null;
  return previews.firstWhere(
    (preview) => preview.canAccept,
    orElse: () => previews.first,
  );
}
