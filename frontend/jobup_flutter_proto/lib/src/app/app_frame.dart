import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_session.dart';
import '../features/jobs/home_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/profile/profile_page.dart';
import '../features/schedule/schedule_page.dart';
import 'app_tab_controller.dart';

class AppFrame extends ConsumerWidget {
  const AppFrame({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(appTabProvider);
    final pages = [
      HomePage(
        openSchedule: () =>
            ref.read(appTabProvider.notifier).select(AppTab.schedule),
      ),
      const SchedulePage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Scaffold(
          appBar: const JobUpBar(),
          body: IndexedStack(index: selectedTab.index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedTab.index,
            height: 72,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) =>
                ref.read(appTabProvider.notifier).select(AppTab.values[value]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: '홈',
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: '내 일정',
              ),
              NavigationDestination(
                icon: Badge(
                  label: Text('2'),
                  child: Icon(Icons.notifications_outlined),
                ),
                selectedIcon: Icon(Icons.notifications),
                label: '알림',
              ),
              NavigationDestination(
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
}

class JobUpBar extends ConsumerWidget implements PreferredSizeWidget {
  const JobUpBar({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: paper,
    surfaceTintColor: Colors.transparent,
    titleSpacing: 20,
    title: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: blue,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'J',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          '잡업',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(width: 6),
        const Text(
          'Job Up',
          style: TextStyle(
            fontSize: 12,
            color: muted,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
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
