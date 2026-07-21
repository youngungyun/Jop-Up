import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/main.dart';

/// 디버그용 위젯 테스트에서 공통으로 사용하는 앱 부팅 도우미입니다.
Future<void> pumpDebugApp(
  WidgetTester tester, {
  Size logicalSize = const Size(390, 844),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(const ProviderScope(child: JobUpApp()));
  await tester.pumpAndSettle();
  await tester.tap(find.text('카카오로 로그인'));
  await tester.pumpAndSettle();
  expectNoFlutterException(tester, step: '앱 부팅');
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
