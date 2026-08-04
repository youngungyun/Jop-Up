import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_tab_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
import '../jobs/providers/waitlist_preview_providers.dart';
import '../survey/survey_pending_page.dart';
import 'models/app_notification.dart';
import 'providers/notification_providers.dart';

enum WaitlistResponse {
  declined('이번 제안은 정중히 거절했어요'),
  accepted('참여한다고 답했어요 · 근무 확정');

  const WaitlistResponse(this.message);

  final String message;
}

const _pendingSurface = Color(0xFFFFDAD2);
const _pendingAccent = Color(0xFFA53B2A);
const _acceptedSurface = Color(0xFFE0EADF);
const _acceptedAccent = Color(0xFF315D3A);

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  final Map<int, WaitlistResponse> _waitlistResponses = {};

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(notificationsProvider);
    return RefreshIndicator(
      onRefresh: ref.read(notificationsProvider.notifier).refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSizing.pagePadding,
        children: [
          _Header(
            unreadCount: inbox.when(
              data: (value) => value.unreadCount,
              loading: () => 0,
              error: (_, _) => 0,
            ),
            onMarkAllRead: () async {
              try {
                await ref.read(notificationsProvider.notifier).markAllRead();
                if (context.mounted) {
                  showAppSnackBar(context, '모든 알림을 읽음으로 표시했어요.');
                }
              } catch (_) {
                if (context.mounted) {
                  showAppSnackBar(context, '알림 상태를 변경하지 못했어요.');
                }
              }
            },
          ),
          const SizedBox(height: 18),
          ...inbox.when(
            loading: () => const [
              Padding(
                padding: EdgeInsets.only(top: 64),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (_, _) => [
              _NotificationError(
                onRetry: ref.read(notificationsProvider.notifier).refresh,
              ),
            ],
            data: (value) {
              if (value.notifications.isEmpty) {
                return const [
                  Padding(
                    padding: EdgeInsets.only(top: 64),
                    child: Center(child: Text('아직 받은 알림이 없어요.')),
                  ),
                ];
              }
              return [
                for (final notification in value.notifications) ...[
                  _dismissibleNotification(notification),
                  const SizedBox(height: 12),
                ],
              ];
            },
          ),
        ],
      ),
    );
  }

  Widget _dismissibleNotification(AppNotification notification) {
    return Dismissible(
      key: ValueKey('notification-${notification.id}'),
      direction: DismissDirection.horizontal,
      background: const _DismissBackground(alignment: Alignment.centerLeft),
      secondaryBackground: const _DismissBackground(
        alignment: Alignment.centerRight,
      ),
      onDismissed: (_) => _dismissNotification(notification.id),
      child: _notificationCard(notification),
    );
  }

  void _dismissNotification(int notificationId) {
    _waitlistResponses.remove(notificationId);
    ref.read(notificationsProvider.notifier).dismiss(notificationId);
  }

  /// 같은 공고의 '공고 취소' 알림이 함께 있으면 이 제안은 무효 — 별도 상태 없이
  /// 알림함 자체에서 파생 계산하므로 재조회·재시작 후에도 판정이 유지된다.
  bool _isOfferRevoked(AppNotification notification) {
    if (notification.jobPostId == null) return false;
    final items =
        ref.watch(notificationsProvider).value?.notifications ?? const [];
    return items.any(
      (item) =>
          item.type == AppNotificationType.jobPostCanceled &&
          item.jobPostId == notification.jobPostId,
    );
  }

  /// 다른 표면(일정 탭 초록 띠)에서 수락·거절한 기록 — 공고 id로 조회.
  WaitlistResponse? _sharedResponse(AppNotification notification) {
    final jobPostId = notification.jobPostId;
    if (jobPostId == null) return null;
    return switch (ref.watch(offerResponsesProvider)['$jobPostId']) {
      OfferResponse.accepted => WaitlistResponse.accepted,
      OfferResponse.declined => WaitlistResponse.declined,
      null => null,
    };
  }

  Widget _notificationCard(AppNotification notification) {
    if (notification.type == AppNotificationType.successionOffer) {
      return _SuccessionOfferCard(
        notification: notification,
        revoked: _isOfferRevoked(notification),
        response:
            _waitlistResponses[notification.id] ??
            _sharedResponse(notification),
        isResponding: ref
            .watch(successionOfferActionProvider)
            .contains(notification.id),
        allowLocalResponse: !ref.watch(notificationsEnabledProvider),
        onOpen: () => _openNotification(notification),
        onDismiss: () => _dismissNotification(notification.id),
        onRespond: (response) async {
          if (notification.isExpired) return;
          final usesLocalResponse = !ref.read(notificationsEnabledProvider);
          if (usesLocalResponse) {
            setState(() => _waitlistResponses[notification.id] = response);
            unawaited(
              ref
                  .read(notificationsProvider.notifier)
                  .markRead(notification.id),
            );
            return;
          }

          final action = ref.read(successionOfferActionProvider.notifier);
          final completed = response == WaitlistResponse.accepted
              ? await action.accept(notification)
              : await action.reject(notification);
          if (!mounted) return;
          if (completed) {
            setState(() => _waitlistResponses[notification.id] = response);
          } else {
            showAppSnackBar(
              context,
              notification.isExpired
                  ? '신청 시간이 지났어요.'
                  : '요청을 처리하지 못했어요. 다시 시도해 주세요.',
            );
          }
        },
      );
    }

    return InkWell(
      onTap: () => _openNotification(notification),
      borderRadius: BorderRadius.circular(18),
      child: NotificationTile(
        icon: _icon(notification.type),
        type: _label(notification.type),
        title: notification.title,
        text: notification.body,
        onDismiss: () => _dismissNotification(notification.id),
      ),
    );
  }

  Future<void> _openNotification(AppNotification notification) async {
    await ref.read(notificationsProvider.notifier).markRead(notification.id);
    if (!mounted) return;
    // 평가 요청은 공고가 아니라 평가 대기 화면으로 보낸다.
    if (notification.type == AppNotificationType.surveyRequest) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SurveyPendingPage()),
      );
      return;
    }
    if (notification.jobPostId != null) {
      ref.read(appTabProvider.notifier).select(AppTab.jobs);
    }
  }

  IconData _icon(AppNotificationType type) => switch (type) {
    AppNotificationType.jobPostCanceled => Icons.event_busy_outlined,
    AppNotificationType.unfilledWarning => Icons.group_off_outlined,
    AppNotificationType.successionOffer => Icons.notifications_active_outlined,
    AppNotificationType.surveyRequest => Icons.rate_review_outlined,
    AppNotificationType.unknown => Icons.notifications_outlined,
  };

  String _label(AppNotificationType type) => switch (type) {
    AppNotificationType.jobPostCanceled => '공고 취소',
    AppNotificationType.unfilledWarning => '미충원 안내',
    AppNotificationType.successionOffer => '승계 제안',
    AppNotificationType.surveyRequest => '평가 요청',
    AppNotificationType.unknown => '알림',
  };
}

class _Header extends StatelessWidget {
  const _Header({required this.unreadCount, required this.onMarkAllRead});

  final int unreadCount;
  final Future<void> Function() onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '놓치면 안 되는 소식',
                    style: TextStyle(color: blue, fontWeight: FontWeight.w800),
                  ),
                  Text('알림', style: Theme.of(context).textTheme.headlineLarge),
                ],
              ),
            ),
            TextButton(
              onPressed: unreadCount == 0 ? null : onMarkAllRead,
              child: const Text('모두 읽음'),
            ),
          ],
        ),
        Text(unreadCount == 0 ? '새 알림이 없어요.' : '새 알림 $unreadCount개가 있어요.'),
      ],
    );
  }
}

class _SuccessionOfferCard extends StatefulWidget {
  const _SuccessionOfferCard({
    required this.notification,
    required this.revoked,
    required this.response,
    required this.isResponding,
    required this.onRespond,
    required this.allowLocalResponse,
    required this.onOpen,
    required this.onDismiss,
  });

  final AppNotification notification;
  final bool revoked;
  final WaitlistResponse? response;
  final bool isResponding;
  final Future<void> Function(WaitlistResponse) onRespond;
  final bool allowLocalResponse;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  State<_SuccessionOfferCard> createState() => _SuccessionOfferCardState();
}

class _SuccessionOfferCardState extends State<_SuccessionOfferCard> {
  Timer? _expiryTimer;

  @override
  void initState() {
    super.initState();
    _scheduleExpiryRefresh();
  }

  @override
  void didUpdateWidget(covariant _SuccessionOfferCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notification.expiresAt != widget.notification.expiresAt) {
      _scheduleExpiryRefresh();
    }
  }

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }

  void _scheduleExpiryRefresh() {
    _expiryTimer?.cancel();
    final expiresAt = widget.notification.expiresAt;
    if (expiresAt == null) return;
    final delay = expiresAt.difference(DateTime.now());
    if (!delay.isNegative) {
      _expiryTimer = Timer(delay + const Duration(milliseconds: 10), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final notification = widget.notification;
    final response = widget.response;
    final expired = notification.isExpired;
    final accepted = response == WaitlistResponse.accepted;
    final surface = accepted ? _acceptedSurface : _pendingSurface;
    final accent = accepted ? _acceptedAccent : _pendingAccent;
    final remaining = notification.expiresAt?.difference(DateTime.now());
    final remainingText = widget.revoked
        ? '구인자가 해당 공고를 취소했습니다.'
        : expired
        ? '신청 시간이 지났어요'
        : remaining != null
        ? '${remaining.inMinutes + 1}분 뒤 신청 마감됩니다'
        : '제안 내용을 확인해 주세요';

    return GestureDetector(
      onTap: widget.onOpen,
      child: Card(
        color: surface,
        child: Padding(
          padding: const EdgeInsets.all(AppSizing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      accepted
                          ? '참여 확정'
                          : expired
                          ? '신청 마감'
                          : '대기 신청',
                      style: TextStyle(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _relativeTime(notification.createdAt),
                    style: const TextStyle(fontSize: 12),
                  ),
                  IconButton(
                    onPressed: widget.onDismiss,
                    icon: const Icon(Icons.close),
                    tooltip: '${notification.title} 알림 닫기',
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                notification.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 5),
              Text(notification.body),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white70,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  response?.message ?? remainingText,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              if (response == null && !expired) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.isResponding || widget.revoked
                            ? null
                            : () => widget.onRespond(WaitlistResponse.declined),
                        child: const Text('거절하기'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: widget.isResponding || widget.revoked
                            ? null
                            : () => widget.onRespond(WaitlistResponse.accepted),
                        child: Text(widget.isResponding ? '신청 중...' : '신청하기'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DismissBackground extends StatelessWidget {
  const _DismissBackground({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(
        Icons.delete_outline,
        color: Theme.of(context).colorScheme.onErrorContainer,
      ),
    );
  }
}

class _NotificationError extends StatelessWidget {
  const _NotificationError({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          const Text('알림을 불러오지 못했어요.'),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: const Text('다시 시도')),
        ],
      ),
    );
  }
}

String _relativeTime(DateTime time) {
  final difference = DateTime.now().difference(time.toLocal());
  if (difference.inMinutes < 1) return '방금 전';
  if (difference.inHours < 1) return '${difference.inMinutes}분 전';
  if (difference.inDays < 1) return '${difference.inHours}시간 전';
  return '${difference.inDays}일 전';
}
