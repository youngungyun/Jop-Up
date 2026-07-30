import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_address_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_interest_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/address_providers.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/interest_district_providers.dart';
import 'package:jobup_flutter_proto/src/features/address/widgets/address_search_dropdown.dart';
import 'package:jobup_flutter_proto/src/features/profile/interest_district_page.dart';

void main() {
  testWidgets('프로필 관심 지역 입력은 주소 검색 결과를 드롭다운으로 보여준다', (tester) async {
    await _pumpPage(tester);

    await tester.enterText(find.byKey(interestDistrictSearchFieldKey), '하남산단');
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('광주광역시 광산구'), findsOneWidget);
    expect(find.text('광주광역시 광산구 하남산단6번로 100'), findsOneWidget);

    await tester.tap(find.text('광주광역시 광산구'));
    await tester.pumpAndSettle();

    expect(find.text('29200'), findsOneWidget);
    expect(find.text('광주광역시 광산구'), findsOneWidget);
  });

  testWidgets('회원가입 관심 지역 등록도 드롭다운 선택 후 완료할 수 있다', (tester) async {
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

    await tester.enterText(find.byKey(interestDistrictSearchFieldKey), '수완로');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('광주광역시 광산구'));
    await tester.pumpAndSettle();

    expect(completeButton().onPressed, isNotNull);
    await tester.tap(find.widgetWithText(FilledButton, '관심 지역 등록 완료'));
    expect(completed, isTrue);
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
        addressRepositoryProvider.overrideWithValue(
          const MockAddressRepository(),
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
