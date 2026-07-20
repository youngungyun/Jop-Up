import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/jobs/home_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/profile/profile_page.dart';
import '../features/schedule/schedule_page.dart';

class AppFrame extends StatefulWidget {
  const AppFrame({super.key});

  @override
  State<AppFrame> createState() => _AppFrameState();
}

enum AppTab { home, schedule, notifications, profile }

class _AppFrameState extends State<AppFrame> {
  AppTab _selectedTab = AppTab.home;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      HomePage(openSchedule: () => _selectTab(AppTab.schedule)),
      const SchedulePage(),
      const NotificationsPage(),
      const ProfilePage(),
    ];
  }

  void _selectTab(AppTab tab) => setState(() => _selectedTab = tab);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Scaffold(
          appBar: const JobUpBar(),
          body: IndexedStack(index: _selectedTab.index, children: _pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedTab.index,
            height: 72,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (value) => _selectTab(AppTab.values[value]),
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

class JobUpBar extends StatelessWidget implements PreferredSizeWidget {
  const JobUpBar({super.key});
  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => AppBar(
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
  );
}
