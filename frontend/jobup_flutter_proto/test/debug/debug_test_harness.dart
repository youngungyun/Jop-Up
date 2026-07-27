import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_address_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/address_providers.dart';
import 'package:jobup_flutter_proto/src/features/auth/auth_session.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/mock_job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/providers/employer_job_posting_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

/// 디버그용 위젯 테스트에서 공통으로 사용하는 앱 부팅 도우미입니다.
///
/// `buildScope`로 `ProviderScope`를 직접 만들어 넘기면 Provider를 바꿔 끼울
/// 수 있습니다. 예를 들어 카메라 권한처럼 실제 기기 기능에 의존하는
/// Provider는 위젯 테스트에서 네이티브 채널을 타면 안 되므로, 반드시
/// Mock으로 override해서 사용해야 합니다. (Riverpod의 `Override` 타입은
/// 패키지 밖으로 공개 export되어 있지 않아, 여기서는 그 타입 이름을 직접
/// 쓰지 않고 `overrides:` 리터럴을 호출부에서 그대로 추론하게 한다.)
Future<void> pumpDebugApp(
  WidgetTester tester, {
  Size logicalSize = const Size(390, 844),
  ProviderScope Function(Widget child)? buildScope,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  const app = JobUpApp();
  // 위젯 테스트는 실제 네트워크 요청을 모두 막기 때문에, 기본
  // HttpJobRepository를 그대로 두면 홈 화면의 공고 목록이 절대 채워지지
  // 않는다. buildScope를 넘기지 않는 호출부는 Mock을 기본값으로 쓴다.
  final scope = buildScope != null
      ? buildScope(app)
      : ProviderScope(
          overrides: [
            jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
          ],
          child: app,
        );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authSessionProvider.overrideWith(
          () => _DebugSignedInAuthSessionController(UserRole.worker),
        ),
      ],
      child: scope,
    ),
  );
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
  ProviderScope Function(Widget child)? buildScope,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  const app = JobUpApp();
  // MockJobPostingRepository는 등록·마감·취소로 내부 상태가 바뀌는
  // stateful 객체라 매번 새로 만든다 — 테스트 간에 상태가 새어나가면 안 된다.
  final scope = buildScope != null
      ? buildScope(app)
      : ProviderScope(
          overrides: [
            jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
            jobPostingRepositoryProvider.overrideWithValue(
              MockJobPostingRepository(),
            ),
            addressRepositoryProvider.overrideWithValue(
              const MockAddressRepository(),
            ),
          ],
          child: app,
        );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authSessionProvider.overrideWith(
          () => _DebugSignedInAuthSessionController(UserRole.employer),
        ),
      ],
      child: scope,
    ),
  );
  await tester.pumpAndSettle();

  expectNoFlutterException(tester, step: '고용주 앱 부팅');
}

class _DebugSignedInAuthSessionController extends AuthSessionController {
  _DebugSignedInAuthSessionController(this.role);

  final UserRole role;

  @override
  AuthSession build() => AuthSession(
    stage: AuthStage.signedIn,
    name: role == UserRole.worker ? '테스트 구직자' : '테스트 사장님',
    provider: AuthProvider.kakao,
    role: role,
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
