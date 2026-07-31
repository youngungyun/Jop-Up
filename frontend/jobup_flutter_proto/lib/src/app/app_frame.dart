import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/auth_session.dart';
import '../features/jobs/home_page.dart';
import '../features/jobs/providers/job_providers.dart';
import '../features/notifications/notifications_page.dart';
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
        constraints: const BoxConstraints(maxWidth: 560),
        child: Scaffold(
          appBar: const JobUpBar(),
          body: IndexedStack(index: selectedTab.index, children: pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedTab.index,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) {
              final tab = AppTab.values[value];
              ref.read(appTabProvider.notifier).select(tab);
              if (tab == AppTab.jobs) {
                ref.invalidate(jobListProvider);
              }
            },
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
