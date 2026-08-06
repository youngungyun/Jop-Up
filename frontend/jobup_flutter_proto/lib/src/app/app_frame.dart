import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_session.dart';
import '../features/jobs/home_page.dart';
import '../features/jobs/providers/job_providers.dart';
import '../features/notifications/notifications_page.dart';
import '../features/notifications/models/app_notification.dart';
import '../features/notifications/providers/notification_providers.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/providers/profile_tutorial_providers.dart';
import '../features/schedule/schedule_page.dart';
import 'app_tab_controller.dart';

class AppFrame extends ConsumerStatefulWidget {
  const AppFrame({super.key});

  @override
  ConsumerState<AppFrame> createState() => _AppFrameState();
}

class _AppFrameState extends ConsumerState<AppFrame> {
  @override
  void initState() {
    super.initState();
    // 가입을 막 마친 회원은 프로필이 비어 있다. 앱에 들어온 첫 순간에
    // "내 정보"로 데려가 무엇을 채워야 하는지 짚어 준다. 첫 프레임이 그려진
    // 뒤에 옮겨야 안내가 카드 위치를 잴 수 있다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(authSessionProvider).isNewMember) return;
      if (!ref.read(profileTutorialProvider.notifier).start()) return;
      ref.read(appTabProvider.notifier).select(AppTab.profile);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AppTab>(appTabProvider, (previous, next) {
      if (previous != AppTab.notifications && next == AppTab.notifications) {
        unawaited(_markExistingNotificationsRead());
      }
    });
    final selectedTab = ref.watch(appTabProvider);
    final foregroundNotification = ref.watch(foregroundNotificationProvider);
    final acceptingOfferIds = ref.watch(successionOfferActionProvider);
    final unreadCount = ref
        .watch(notificationsProvider)
        .when(
          data: (inbox) => inbox.unreadCount,
          loading: () => 0,
          error: (_, _) => 0,
        );
    // 순서는 AppTab 열거형과 반드시 같아야 한다.
    const pages = [
      SchedulePage(),
      HomePage(),
      NotificationsPage(),
      ProfilePage(),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Scaffold(
          appBar: const JobUpBar(),
          body: Stack(
            children: [
              Positioned.fill(
                child: IndexedStack(index: selectedTab.index, children: pages),
              ),
              Positioned(
                top: 12,
                left: 16,
                right: 16,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: foregroundNotification == null
                      ? const SizedBox.shrink()
                      : _InAppNotificationBanner(
                          key: ValueKey(foregroundNotification.id),
                          notification: foregroundNotification,
                          isAccepting: acceptingOfferIds.contains(
                            foregroundNotification.id,
                          ),
                          onDismiss: () => ref
                              .read(foregroundNotificationProvider.notifier)
                              .dismiss(),
                          onOpen: () {
                            ref
                                .read(foregroundNotificationProvider.notifier)
                                .dismiss();
                            unawaited(
                              ref
                                  .read(notificationsProvider.notifier)
                                  .markRead(foregroundNotification.id),
                            );
                            ref
                                .read(appTabProvider.notifier)
                                .select(AppTab.notifications);
                          },
                          onAccept: () => _acceptOffer(foregroundNotification),
                          onReject: () => _rejectOffer(foregroundNotification),
                        ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedTab.index,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) {
              final tab = AppTab.values[value];
              ref.read(appTabProvider.notifier).select(tab);
              if (tab == AppTab.jobs) {
                ref.invalidate(jobListProvider);
              } else if (tab == AppTab.notifications) {
                unawaited(
                  ref
                      .read(notificationRuntimeProvider)
                      .requestPermissionAndRegister(),
                );
              }
            },
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note),
                label: '내 일정',
              ),
              const NavigationDestination(
                icon: Icon(Icons.work_outline),
                selectedIcon: Icon(Icons.work),
                label: '일자리 찾기',
              ),
              NavigationDestination(
                icon: unreadCount == 0
                    ? const Icon(Icons.notifications_outlined)
                    : Badge(
                        label: Text('$unreadCount'),
                        child: const Icon(Icons.notifications_outlined),
                      ),
                selectedIcon: unreadCount == 0
                    ? const Icon(Icons.notifications)
                    : Badge(
                        label: Text('$unreadCount'),
                        child: const Icon(Icons.notifications),
                      ),
                label: '알림',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: '내 정보',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _markExistingNotificationsRead() async {
    try {
      final inbox = await ref.read(notificationsProvider.future);
      if (!mounted || inbox.unreadCount == 0) return;
      await ref.read(notificationsProvider.notifier).markAllRead();
    } catch (_) {
      // 읽음 처리 실패가 알림 화면 진입을 막지 않게 한다. 사용자는 화면의
      // 모두 읽음 버튼으로 다시 시도할 수 있다.
    }
  }

  Future<void> _acceptOffer(AppNotification notification) async {
    final accepted = await ref
        .read(successionOfferActionProvider.notifier)
        .accept(notification);
    if (!mounted) return;

    if (accepted) {
      ref.read(foregroundNotificationProvider.notifier).dismiss();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accepted
              ? '신청이 완료됐어요. 내 일정에서 확인해 주세요.'
              : notification.isExpired
              ? '신청 시간이 지났어요.'
              : '신청하지 못했어요. 알림에서 다시 확인해 주세요.',
        ),
      ),
    );
  }

  Future<void> _rejectOffer(AppNotification notification) async {
    final rejected = await ref
        .read(successionOfferActionProvider.notifier)
        .reject(notification);
    if (!mounted) return;

    if (rejected) {
      ref.read(foregroundNotificationProvider.notifier).dismiss();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          rejected
              ? '승계 제안을 거절했어요.'
              : notification.isExpired
              ? '신청 시간이 지났어요.'
              : '거절하지 못했어요. 알림에서 다시 확인해 주세요.',
        ),
      ),
    );
  }
}

class _InAppNotificationBanner extends StatelessWidget {
  const _InAppNotificationBanner({
    super.key,
    required this.notification,
    required this.isAccepting,
    required this.onDismiss,
    required this.onOpen,
    required this.onAccept,
    required this.onReject,
  });

  final AppNotification notification;
  final bool isAccepting;
  final VoidCallback onDismiss;
  final VoidCallback onOpen;
  final Future<void> Function() onAccept;
  final Future<void> Function() onReject;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white,
      elevation: 10,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: CircleAvatar(
                  radius: 20,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.notifications_active,
                    color: scheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '새 알림',
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                    if (notification.relatedJobTitle case final jobTitle?) ...[
                      const SizedBox(height: 6),
                      Text(
                        '공고 · $jobTitle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (notification.type ==
                            AppNotificationType.successionOffer) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: notification.isExpired || isAccepting
                                  ? null
                                  : onReject,
                              child: const Text('거절하기'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: notification.isExpired || isAccepting
                                  ? null
                                  : onAccept,
                              child: Text(
                                notification.isExpired
                                    ? '신청 시간 지남'
                                    : isAccepting
                                    ? '신청 중...'
                                    : '신청하기',
                              ),
                            ),
                          ),
                        ] else
                          TextButton(
                            onPressed: onOpen,
                            child: const Text('알림 보기'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '알림 닫기',
                onPressed: onDismiss,
                icon: const Icon(Icons.close, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class JobUpBar extends ConsumerWidget implements PreferredSizeWidget {
  const JobUpBar({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(68);

  // 앱 이름은 아이콘과 스플래시가 이미 알려 주므로 앱바에서는 뺐다.
  // 화면 폭을 목록에 온전히 넘기려는 것이기도 하다.
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppBar(
    automaticallyImplyLeading: false,
    // 색 띠만 있고 비어 있으면 헤더가 아니라 잘린 면처럼 보인다.
    title: const Text('JobUp'),
    // 배경은 테마(appBarTheme)가 역할색으로 칠한다. 여기서 덮으면
    // 구직자·구인자 색 구분이 사라진다.
    surfaceTintColor: Colors.transparent,
    actions: [
      IconButton(
        tooltip: '로그아웃',
        onPressed: () => ref.read(authSessionProvider.notifier).signOut(),
        icon: const Icon(Icons.logout),
      ),
      const SizedBox(width: 8),
    ],
  );
}
