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
    // 순서는 AppTab 열거형과 반드시 같아야 한다.
    const pages = [
      SchedulePage(),
      HomePage(),
      NotificationsPage(),
      ProfilePage(),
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
                icon: Icon(Icons.event_note_outlined),
                selectedIcon: Icon(Icons.event_note),
                label: '내 일정',
              ),
              NavigationDestination(
                icon: Icon(Icons.work_outline),
                selectedIcon: Icon(Icons.work),
                label: '일자리 찾기',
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

  // 앱 이름은 아이콘과 스플래시가 이미 알려 주므로 앱바에서는 뺐다.
  // 화면 폭을 목록에 온전히 넘기려는 것이기도 하다.
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: paper,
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
