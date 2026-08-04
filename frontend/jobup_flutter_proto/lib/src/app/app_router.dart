import 'package:flutter/material.dart';

import '../features/auth/login_page.dart';
import '../features/jobs/ai_job_results_page.dart';
import '../features/jobs/job_application_flow.dart';
import '../features/jobs/models/job.dart';
import '../features/profile/availability_page.dart';
import '../features/profile/certificate_page.dart';
import '../features/profile/introduction_edit_page.dart';
import '../features/profile/interest_district_page.dart';
import '../features/profile/profile_edit_page.dart';
import '../features/profile/resume_page.dart';
import '../features/profile/work_experience_page.dart';
import '../features/settlement/settlement_history_page.dart';
import '../features/auth/access_denied_page.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const profileEdit = '/profile/edit';
  static const profileResume = '/profile/resume';
  static const profileAvailability = '/profile/availability';
  static const profileWorkExperience = '/profile/work-experience';
  static const profileCertificate = '/profile/certificate';
  static const profileIntroduction = '/profile/introduction';
  static const profileInterestDistricts = '/profile/interest-districts';
  static const settlementHistory = '/settlement';
  static const jobApplicationConfirm = '/jobs/application/confirm';

  /// AI 대화 결과 화면. 화면상의 입구는 없고 대화가 끝났을 때만 이동한다.
  static const aiJobResults = '/jobs/ai-results';
  static const accessDenied = '/access-denied';
}

abstract final class AppRouter {
  static Route<void> onGenerateRoute(RouteSettings settings) {
    return switch (settings.name) {
      AppRoutes.home => _page(settings, const AuthGate()),
      AppRoutes.profileEdit => _page(settings, const ProfileEditPage()),
      AppRoutes.profileResume => _page(settings, const ResumePage()),
      AppRoutes.profileAvailability => _page(
        settings,
        const AvailabilityPage(),
      ),
      AppRoutes.profileWorkExperience => _page(
        settings,
        const WorkExperiencePage(),
      ),
      AppRoutes.profileCertificate => _page(settings, const CertificatePage()),
      AppRoutes.profileIntroduction => _page(
        settings,
        const IntroductionEditPage(),
      ),
      AppRoutes.profileInterestDistricts => _page(
        settings,
        const InterestDistrictPage(),
      ),
      AppRoutes.settlementHistory => _page(
        settings,
        const SettlementHistoryPage(),
      ),
      AppRoutes.jobApplicationConfirm => _jobRoute(
        settings,
        (job) => JobApplicationPage(job: job),
      ),
      AppRoutes.aiJobResults => _page(settings, const AiJobResultsPage()),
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
