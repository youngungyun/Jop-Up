import 'package:flutter/material.dart';

import '../features/auth/login_page.dart';
import '../features/jobs/job_application_flow.dart';
import '../features/jobs/models/job.dart';
import '../features/profile/availability_page.dart';
import '../features/profile/resume_page.dart';
import '../features/auth/access_denied_page.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const profileResume = '/profile/resume';
  static const profileAvailability = '/profile/availability';
  static const jobApplicationConfirm = '/jobs/application/confirm';
  static const jobApplicationSuccess = '/jobs/application/success';
  static const accessDenied = '/access-denied';
}

abstract final class AppRouter {
  static Route<void> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.home => _page(settings, const AuthGate()),
      AppRoutes.profileResume => _page(settings, const ResumePage()),
      AppRoutes.profileAvailability => _page(
        settings,
        const AvailabilityPage(),
      ),
      AppRoutes.jobApplicationConfirm => _jobRoute(
        settings,
        (job) => ActionPage(
          title: '이 일자리를 신청할까요?',
          subtitle: '신청하면 바로 확정됩니다.\n따로 연락을 기다릴 필요가 없어요.',
          job: job,
          notice: '근무 직전에 취소하거나 나오지 않으면 활동 점수가 깎여 다음 신청이 제한될 수 있어요.',
          action: '신청하고 확정하기',
          onAction: (context) => Navigator.of(context).pushReplacementNamed(
            AppRoutes.jobApplicationSuccess,
            arguments: job,
          ),
        ),
      ),
      AppRoutes.jobApplicationSuccess => _jobRoute(
        settings,
        (job) => SuccessPage(job: job),
      ),
      AppRoutes.accessDenied => _page(settings, const AccessDeniedPage()),
      _ => _page(settings, const _RouteNotFoundPage()),
    };
  }

  static MaterialPageRoute<void> _jobRoute(
    RouteSettings settings,
    Widget Function(Job job) builder,
  ) {
    final argument = settings.arguments;
    if (argument is! Job) {
      return _page(settings, const _RouteNotFoundPage());
    }
    return _page(settings, builder(argument));
  }

  static MaterialPageRoute<void> _page(RouteSettings settings, Widget child) {
    return MaterialPageRoute<void>(settings: settings, builder: (_) => child);
  }
}

class _RouteNotFoundPage extends StatelessWidget {
  const _RouteNotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('화면을 찾을 수 없어요')),
      body: Center(
        child: FilledButton(
          onPressed: () => Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
          child: const Text('홈으로 돌아가기'),
        ),
      ),
    );
  }
}
