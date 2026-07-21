import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTab { home, schedule, notifications, profile }

final appTabProvider = NotifierProvider<AppTabController, AppTab>(
  AppTabController.new,
  name: 'appTabProvider',
);

class AppTabController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.home;

  void select(AppTab tab) {
    state = tab;
  }
}
