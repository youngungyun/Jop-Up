import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_providers.dart';
import '../../app/app_tab_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common_widgets.dart';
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
                  _notificationCard(notification),
                  const SizedBox(height: 12),
                ],
              ];
            },
          ),
        ],
      ),
    );
  }

  Widget _notificationCard(AppNotification notification) {
    if (notification.type == AppNotificationType.successionOffer) {
      return _SuccessionOfferCard(
        notification: notification,
        response: _waitlistResponses[notification.id],
        allowLocalResponse: !ref.watch(appConfigProvider).enableNotifications,
        onOpen: () => _openNotification(notification),
        onRespond: (response) {
          setState(() => _waitlistResponses[notification.id] = response);
          unawaited(
            ref.read(notificationsProvider.notifier).markRead(notification.id),
          );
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
      ),
    );
  }

  Future<void> _openNotification(AppNotification notification) async {
    await ref.read(notificationsProvider.notifier).markRead(notification.id);
    if (notification.jobPostId != null) {
      ref.read(appTabProvider.notifier).select(AppTab.jobs);
    }
  }

  IconData _icon(AppNotificationType type) => switch (type) {
    AppNotificationType.jobPostCanceled => Icons.event_busy_outlined,
    AppNotificationType.unfilledWarning => Icons.group_off_outlined,
    AppNotificationType.successionOffer => Icons.notifications_active_outlined,
    AppNotificationType.unknown => Icons.notifications_outlined,
  };

  String _label(AppNotificationType type) => switch (type) {
    AppNotificationType.jobPostCanceled => '공고 취소',
    AppNotificationType.unfilledWarning => '미충원 안내',
    AppNotificationType.successionOffer => '승계 제안',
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

class _SuccessionOfferCard extends StatelessWidget {
  const _SuccessionOfferCard({
    required this.notification,
    required this.response,
    required this.onRespond,
    required this.allowLocalResponse,
    required this.onOpen,
  });

  final AppNotification notification;
  final WaitlistResponse? response;
  final ValueChanged<WaitlistResponse> onRespond;
  final bool allowLocalResponse;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final accepted = response == WaitlistResponse.accepted;
    final surface = accepted ? _acceptedSurface : _pendingSurface;
    final accent = accepted ? _acceptedAccent : _pendingAccent;
    final remaining = notification.expiresAt?.difference(DateTime.now());
    final remainingText = remaining != null && !remaining.isNegative
        ? '${remaining.inMinutes + 1}분 안에 알려주세요'
        : '제안 내용을 확인해 주세요';

    return GestureDetector(
      onTap: onOpen,
      child: Card(
        color: surface,
        child: Padding(
          padding: const EdgeInsets.all(AppSizing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    accepted ? '참여 확정' : '대기 신청',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    _relativeTime(notification.createdAt),
                    style: const TextStyle(fontSize: 12),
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
              if (response == null && allowLocalResponse) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => onRespond(WaitlistResponse.declined),
                        child: const Text('이번엔 안 할게요'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => onRespond(WaitlistResponse.accepted),
                        child: const Text('할게요'),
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
