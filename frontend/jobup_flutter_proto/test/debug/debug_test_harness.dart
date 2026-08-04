import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_address_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/address_providers.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/mock_attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/providers/attendance_providers.dart';
import 'package:jobup_flutter_proto/src/features/auth/auth_session.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/mock_job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/providers/employer_job_posting_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_application_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_waitlist_preview_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/waitlist_preview_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_application_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/waitlist_preview_providers.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_member_metrics_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/member_metrics_providers.dart';
import 'package:jobup_flutter_proto/src/features/schedule/data/mock_schedule_repository.dart';
import 'package:jobup_flutter_proto/src/features/schedule/providers/schedule_providers.dart';
import 'package:jobup_flutter_proto/src/features/schedule/schedule_page.dart';
import 'package:jobup_flutter_proto/src/features/settlement/data/mock_settlement_repository.dart';
import 'package:jobup_flutter_proto/src/features/settlement/providers/settlement_providers.dart';

/// 디버그용 위젯 테스트에서 공통으로 사용하는 앱 부팅 도우미입니다.
///
/// `buildScope`에는 인증 상태와 기본 Mock이 포함된 [ProviderScope]를
/// 전달합니다. 호출부는 `baseScope.overrides`를 펼쳐 테스트별 override를
/// 추가해야 합니다. Scope를 중첩하지 않아 모든 Provider가 같은 Container의
/// override를 사용하도록 보장합니다.
/// [isNewMember]를 켜면 가입을 막 마친 회원으로 부팅합니다. 프로필 등록 안내
/// 처럼 신규 회원에게만 뜨는 화면을 확인할 때 씁니다.
Future<void> pumpDebugApp(
  WidgetTester tester, {
  Size logicalSize = const Size(390, 844),
  ProviderScope Function(ProviderScope baseScope)? buildScope,
  bool isNewMember = false,
  WaitlistPreviewRepository? waitlistRepository,
  AttendanceRepository? attendanceRepository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  const app = JobUpApp();
  // 위젯 테스트는 실제 네트워크 요청을 모두 막기 때문에, 기본
  // HttpJobRepository를 그대로 두면 홈 화면의 공고 목록이 절대 채워지지
  // 않는다. buildScope를 넘기지 않는 호출부는 Mock을 기본값으로 쓴다.
  final baseScope = ProviderScope(
    overrides: [
      authSessionProvider.overrideWith(
        () => _DebugSignedInAuthSessionController(
          UserRole.worker,
          isNewMember: isNewMember,
        ),
      ),
      jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
      jobApplicationRepositoryProvider.overrideWithValue(
        const MockJobApplicationRepository(),
      ),
      waitlistPreviewRepositoryProvider.overrideWithValue(
        waitlistRepository ?? MockWaitlistPreviewRepository(),
      ),
      scheduleRepositoryProvider.overrideWithValue(
        const MockScheduleRepository(),
      ),
      settlementRepositoryProvider.overrideWithValue(
        const MockSettlementRepository(),
      ),
      memberMetricsRepositoryProvider.overrideWithValue(
        const MockMemberMetricsRepository(),
      ),
      attendanceRepositoryProvider.overrideWithValue(
        attendanceRepository ?? MockAttendanceRepository(),
      ),
    ],
    child: app,
  );
  final scope = buildScope?.call(baseScope) ?? baseScope;

  await tester.pumpWidget(scope);
  await tester.pumpAndSettle();
  expectNoFlutterException(tester, step: '앱 부팅');
}

/// 고용주(구인자) 흐름 디버그 테스트에서 공통으로 사용하는 앱 부팅 도우미입니다.
///
/// 인증 화면을 직접 조작하지 않고 로그인 완료 상태를 Provider로 주입합니다.
/// 인증 UI가 바뀌어도 고용주·출퇴근·설문 테스트가 함께 깨지지 않게 하기
/// 위한 테스트 경계입니다.
Future<void> pumpDebugAppAsEmployer(
  WidgetTester tester, {
  Size logicalSize = const Size(390, 844),
  ProviderScope Function(ProviderScope baseScope)? buildScope,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  const app = JobUpApp();
  // MockJobPostingRepository는 등록·마감·취소로 내부 상태가 바뀌는
  // stateful 객체라 매번 새로 만든다 — 테스트 간에 상태가 새어나가면 안 된다.
  final baseScope = ProviderScope(
    overrides: [
      authSessionProvider.overrideWith(
        () => _DebugSignedInAuthSessionController(UserRole.employer),
      ),
      jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
      jobPostingRepositoryProvider.overrideWithValue(
        MockJobPostingRepository(),
      ),
      addressRepositoryProvider.overrideWithValue(
        const MockAddressRepository(),
      ),
      jobApplicationRepositoryProvider.overrideWithValue(
        const MockJobApplicationRepository(),
      ),
      waitlistPreviewRepositoryProvider.overrideWithValue(
        MockWaitlistPreviewRepository(),
      ),
      scheduleRepositoryProvider.overrideWithValue(
        const MockScheduleRepository(),
      ),
      settlementRepositoryProvider.overrideWithValue(
        const MockSettlementRepository(),
      ),
      memberMetricsRepositoryProvider.overrideWithValue(
        const MockMemberMetricsRepository(),
      ),
      attendanceRepositoryProvider.overrideWithValue(
        MockAttendanceRepository(),
      ),
    ],
    child: app,
  );
  final scope = buildScope?.call(baseScope) ?? baseScope;

  await tester.pumpWidget(scope);
  await tester.pumpAndSettle();

  expectNoFlutterException(tester, step: '고용주 앱 부팅');
}

class _DebugSignedInAuthSessionController extends AuthSessionController {
  _DebugSignedInAuthSessionController(this.role, {this.isNewMember = false});

  final UserRole role;
  final bool isNewMember;

  @override
  AuthSession build() => AuthSession(
    stage: AuthStage.signedIn,
    name: role == UserRole.worker ? '테스트 구직자' : '테스트 사장님',
    provider: AuthProvider.kakao,
    role: role,
    isNewMember: isNewMember,
  );
}

/// 동작 전후를 콘솔에 남기고, Flutter 프레임 예외가 있으면 즉시 실패시킵니다.
Future<void> debugStep(
  WidgetTester tester,
  String label,
  Future<void> Function() action,
) async {
  debugPrint('[DEBUG] 시작: $label');
  await action();
  await tester.pumpAndSettle();
  expectNoFlutterException(tester, step: label);
  debugPrint('[DEBUG] 완료: $label');
}

/// 하단 내비게이션의 탭으로 이동하고 렌더링 예외를 확인합니다.
Future<void> openBottomTab(WidgetTester tester, String label) {
  return debugStep(tester, '$label 탭 이동', () async {
    await tester.tap(find.text(label).last);
  });
}

/// 앱을 열면 "내 일정"이 먼저 보이므로, 공고 목록을 다루는 테스트는
/// 부팅 직후 이 함수로 "일자리 찾기" 탭에 들어가야 합니다.
Future<void> openJobsTab(WidgetTester tester) =>
    openBottomTab(tester, '일자리 찾기');

/// 대상을 화면 안으로 옮긴 뒤 누릅니다.
///
/// 글꼴·여백을 키운 뒤로는 예전에 한 화면에 들어왔던 버튼이 접힘선 아래로
/// 밀려날 수 있습니다. 화면 밖 좌표를 그냥 누르면 아무 일도 일어나지 않고
/// 뒤늦게 엉뚱한 단정문에서 실패하므로, 누르기 전에 항상 보이게 만듭니다.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// "내 일정" 달력을 [target]이 있는 주로 옮기고 그 날짜를 고릅니다.
///
/// 달력은 오늘이 있는 주에서 시작하므로, 주 이동 화살표를 필요한 횟수만큼
/// 누른 뒤 날짜 칸을 누릅니다.
Future<void> goToScheduleDate(
  WidgetTester tester,
  DateTime target, {
  DateTime? fromDate,
}) async {
  DateTime mondayOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  final origin = fromDate ?? DateTime.now();
  final days = mondayOf(target).difference(mondayOf(origin)).inDays;
  final weeks = (days / 7).round();
  final tooltip = weeks < 0 ? '이전 주' : '다음 주';
  for (var step = 0; step < weeks.abs(); step++) {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  await tester.tap(find.byKey(scheduleDayKey(target)));
  await tester.pumpAndSettle();
}

/// 스크롤 가능한 화면에서 대상 위젯을 찾을 때까지 이동합니다.
Future<void> scrollTo(
  WidgetTester tester,
  Finder target, {
  double delta = 300,
}) async {
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  expectNoFlutterException(tester, step: '대상 위젯까지 스크롤');
}

/// RenderFlex overflow, build 오류 등 테스트 프레임에서 수집된 예외를 확인합니다.
void expectNoFlutterException(WidgetTester tester, {required String step}) {
  final exception = tester.takeException();
  expect(exception, isNull, reason: '[$step] 중 Flutter 예외 발생: $exception');
}

/// 실패 지점을 찾기 어려울 때 현재 렌더링된 Text 값을 콘솔에 출력합니다.
void dumpVisibleText(WidgetTester tester) {
  final values =
      tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data)
          .whereType<String>()
          .where((value) => value.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  debugPrint('[DEBUG] 화면 Text (${values.length}개)');
  for (final value in values) {
    debugPrint('  - ${value.replaceAll('\n', ' / ')}');
  }
}
