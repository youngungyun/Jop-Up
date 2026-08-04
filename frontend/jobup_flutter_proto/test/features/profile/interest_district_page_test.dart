@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/profile/interest_district_page_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_interest_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/district_providers.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/interest_district_providers.dart';
import 'package:jobup_flutter_proto/src/features/address/widgets/district_search_sheet.dart';
import 'package:jobup_flutter_proto/src/features/profile/interest_district_page.dart';

void main() {
  testWidgets('검색어를 입력하기 전에는 행정구역 목록을 보여주지 않는다', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.byKey(interestDistrictSearchButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('찾고 싶은 행정구역을 검색해 주세요.'), findsOneWidget);
    expect(find.text('광주광역시 동구'), findsNothing);
    expect(find.text('광주광역시 광산구'), findsNothing);
  });

  testWidgets('프로필 관심 지역 입력은 시군구만 지역 선택창에 보여준다', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.byKey(interestDistrictSearchButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(interestDistrictSearchFieldKey), '광산');
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('광주광역시 광산구'), findsOneWidget);
    expect(find.textContaining('하남'), findsNothing);
    expect(find.textContaining('수완'), findsNothing);

    await tester.tap(find.text('광주광역시 광산구'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(districtSelectionCompleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('29200'), findsOneWidget);
    expect(find.text('광주광역시 광산구'), findsOneWidget);
  });

  testWidgets('회원가입 관심 지역 등록도 지역 선택창에서 완료할 수 있다', (tester) async {
    var completed = false;
    await _pumpPage(
      tester,
      onboarding: true,
      onComplete: () => completed = true,
    );

    FilledButton completeButton() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '관심 지역 등록 완료'),
    );
    expect(completeButton().onPressed, isNull);

    await tester.tap(find.byKey(interestDistrictSearchButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(interestDistrictSearchFieldKey), '광산');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('광주광역시 광산구'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(districtSelectionCompleteButtonKey));
    await tester.pumpAndSettle();

    expect(completeButton().onPressed, isNotNull);
    await tester.tap(find.widgetWithText(FilledButton, '관심 지역 등록 완료'));
    expect(completed, isTrue);
  });

  testWidgets('지역 선택창에서 여러 시군구를 한 번에 등록한다', (tester) async {
    await _pumpPage(tester);

    await tester.tap(find.byKey(interestDistrictSearchButtonKey));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(interestDistrictSearchFieldKey), '광주');
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('광주광역시 동구'));
    await tester.tap(find.text('광주광역시 서구'));
    await tester.pump();

    expect(find.text('2개 지역 선택 완료'), findsOneWidget);
    await tester.tap(find.byKey(districtSelectionCompleteButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('광주광역시 동구'), findsOneWidget);
    expect(find.text('광주광역시 서구'), findsOneWidget);
  });
}

Future<void> _pumpPage(
  WidgetTester tester, {
  bool onboarding = false,
  VoidCallback? onComplete,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentMemberIdProvider.overrideWithValue(1),
        districtRepositoryProvider.overrideWithValue(
          const MockDistrictRepository(),
        ),
        interestDistrictRepositoryProvider.overrideWithValue(
          MockInterestDistrictRepository(),
        ),
      ],
      child: MaterialApp(
        home: InterestDistrictPage(
          onboarding: onboarding,
          onComplete: onComplete,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
