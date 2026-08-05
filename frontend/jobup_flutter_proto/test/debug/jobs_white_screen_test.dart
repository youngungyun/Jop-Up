import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_certificate_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_work_preference_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/certificate_providers.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/work_preference_providers.dart';

import 'debug_test_harness.dart';

void main() {
  Future<void> boot(WidgetTester tester) => pumpDebugApp(
    tester,
    buildScope: (base) => ProviderScope(
      overrides: [
        ...base.overrides,
        workPreferenceRepositoryProvider.overrideWithValue(
          MockWorkPreferenceRepository(),
        ),
        certificateRepositoryProvider.overrideWithValue(
          MockCertificateRepository(),
        ),
      ],
      child: base.child,
    ),
  );

  testWidgets('부팅과 일자리 찾기 탭이 예외 없이 렌더링된다', (tester) async {
    // 홈은 첫 프레임에 너비 제약이 없는 상태로 그려진다. 필터 컨트롤이 무한
    // 너비를 못 견디면 흰 화면(레이아웃 예외)이 된다.
    await boot(tester);
    await openJobsTab(tester);
    expect(find.text('필터'), findsOneWidget);
  });

  testWidgets('지역·자격증·근무 조건·근무 시간을 골라 적용하면 활성 칩이 그려지고 지역으로 좁혀진다', (
    tester,
  ) async {
    await boot(tester);
    await openJobsTab(tester);

    await tapVisible(tester, find.text('필터'));

    // 지역: 검색으로 추가(검색 필드 중 첫 번째).
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, '수완');
    await tester.pumpAndSettle();
    await tester.tap(find.text('광산구 수완동').last);
    await tester.pumpAndSettle();

    // 자격증: 검색으로 추가(검색 필드 중 두 번째).
    await tester.ensureVisible(find.byType(TextField).last);
    await tester.enterText(find.byType(TextField).last, '운전');
    await tester.pumpAndSettle();
    await tester.tap(find.text('운전면허').last);
    await tester.pumpAndSettle();

    // 근무 조건(칩) + 근무 시간(칩).
    await tapVisible(tester, find.text('서서 하는 일'));
    await tapVisible(tester, find.text('오전'));

    await tapVisible(tester, find.textContaining('적용하기'));

    // 홈 상단에 활성 필터 칩이 모두 그려져야 한다(무한 너비에서도 예외 없이).
    expect(find.text('광산구 수완동'), findsOneWidget);
    expect(find.text('운전면허'), findsOneWidget);
    expect(find.text('서서 하는 일'), findsOneWidget);
    expect(find.text('오전'), findsOneWidget);
    expect(find.text('초기화'), findsOneWidget);

    // 지역 필터는 앱에서 좁힌다: 세 건 중 수완동 한 건으로 줄어든다.
    // (카드 자체는 목록 아래라 lazy ListView가 아직 안 그리므로 건수로 확인.)
    expect(find.text('1개의 일자리를 찾았어요'), findsOneWidget);
  });

  testWidgets('근무 시간대를 여러 개 동시에 고를 수 있다', (tester) async {
    await boot(tester);
    await openJobsTab(tester);

    await tapVisible(tester, find.text('필터'));
    await tapVisible(tester, find.text('오전'));
    await tapVisible(tester, find.text('오후'));
    await tapVisible(tester, find.textContaining('적용하기'));

    // 단일 선택이 아니라 둘 다 활성 칩으로 남아야 한다.
    expect(find.text('오전'), findsOneWidget);
    expect(find.text('오후'), findsOneWidget);
  });
}
