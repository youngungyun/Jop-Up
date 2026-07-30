import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 하단 탭 순서. 앱을 열면 "내 일정"이 먼저 보인다.
/// 이미 잡힌 근무를 확인하는 일이 새 공고를 찾는 일보다 잦아서다.
enum AppTab { schedule, jobs, notifications, profile }

final appTabProvider = NotifierProvider<AppTabController, AppTab>(
  AppTabController.new,
  name: 'appTabProvider',
);

class AppTabController extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.schedule;

  void select(AppTab tab) {
    state = tab;
  }
}
