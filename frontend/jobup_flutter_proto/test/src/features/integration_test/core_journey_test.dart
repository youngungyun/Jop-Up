@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/src/features/integration_test/core_journey_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/app/app_frame.dart';
import 'package:jobup_flutter_proto/src/app/app_router.dart';
import 'package:jobup_flutter_proto/src/features/address/data/interest_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/data/mock_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/models/district_option.dart';
import 'package:jobup_flutter_proto/src/features/address/models/interest_district.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/district_providers.dart';
import 'package:jobup_flutter_proto/src/features/address/providers/interest_district_providers.dart';
import 'package:jobup_flutter_proto/src/features/auth/login_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_application_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/home_page.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_application_providers.dart';
import 'package:jobup_flutter_proto/src/features/jobs/providers/job_providers.dart';

void main() {
  Widget createTestApp() {
    final interestDistrictRepository = _MemoryInterestDistrictRepository();
    return ProviderScope(
      overrides: [
        jobRepositoryProvider.overrideWithValue(const MockJobRepository()),
        jobApplicationRepositoryProvider.overrideWithValue(
          const MockJobApplicationRepository(),
        ),
        districtRepositoryProvider.overrideWithValue(
          const MockDistrictRepository(),
        ),
        interestDistrictRepositoryProvider.overrideWithValue(
          interestDistrictRepository,
        ),
      ],
      child: const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: AuthGate(),
      ),
    );
  }

  group('S15P11C205-84 Core Journey Tests', () {
    testWidgets('1. 신규 구직자 회원가입 흐름 (역할 선택 -> 프로필 입력 -> 완료)', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 로그인 화면에서 '회원가입' 버튼 탭
      await tester.tap(find.text('회원가입'));
      await tester.pumpAndSettle();

      // 회원가입 페이지에서 구직자 역할을 선택한 뒤 '카카오로 회원가입' 탭
      expect(find.text('카카오로 회원가입'), findsOneWidget);
      await tester.tap(find.text('구직자'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('카카오로 회원가입'));
      await tester.pumpAndSettle();

      // 구직자 정보 입력 폼
      expect(find.text('구직자 정보 입력'), findsOneWidget);

      // 이름 입력
      await tester.enterText(find.byType(TextFormField), '문성준');

      await tester.tap(find.text('가입 완료'));
      await tester.pumpAndSettle();

      // 가입 API 완료 후 관심 지역을 별도 등록한다.
      expect(find.text('관심 지역 등록'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '관심 지역 등록 완료'),
            )
            .onPressed,
        isNull,
      );

      await tester.tap(
        find.byKey(const Key('interest-district-search-button')),
      );
      await tester.pumpAndSettle();
      final districtSearchField = find.byKey(
        const Key('interest-district-search-field'),
      );
      await tester.enterText(districtSearchField, '광주');
      await tester.pump(const Duration(milliseconds: 500));
      final gwangsanOption = find.byKey(
        const Key('interest-district-option-29200'),
      );
      await tester.ensureVisible(gwangsanOption);
      await tester.pumpAndSettle();
      await tester.tap(gwangsanOption);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('district-selection-complete-button')),
      );
      await tester.pumpAndSettle();

      final onboardingCompleteButton = find.widgetWithText(
        FilledButton,
        '관심 지역 등록 완료',
      );
      await tester.ensureVisible(onboardingCompleteButton);
      await tester.pumpAndSettle();
      await tester.tap(onboardingCompleteButton);
      await tester.pumpAndSettle();

      // 관심 지역 등록 완료 후 구직자 홈(AppFrame) 진입 확인
      expect(find.byType(AppFrame), findsOneWidget);

      await tester.tap(find.text('일자리 찾기').last);
      await tester.pumpAndSettle();
      expect(find.text('3개의 일자리를 찾았어요'), findsOneWidget);
    });

    testWidgets('2. 공고 목록 조회 및 상세 화면 신청 흐름', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // 카카오 로그인(바로 구직자로 로그인됨)
      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('일자리 찾기').last);
      await tester.pumpAndSettle();

      // 스크롤하여 공고 리스트가 나타나도록 함
      final jobCardFinder = find.text('하남동 물류센터 소포 분류');
      await tester.dragUntilVisible(
        jobCardFinder,
        find.byType(Scrollable).first,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      // 첫 번째 공고 카드 탭
      await tester.tap(jobCardFinder);
      await tester.pumpAndSettle();

      // 바텀시트(공고 상세) 열림 확인
      expect(find.text('이 일 신청하기'), findsOneWidget);

      // 신청하기 탭
      final applyButton = find.widgetWithText(FilledButton, '이 일 신청하기');
      await tester.ensureVisible(applyButton);
      await tester.pumpAndSettle();
      await tester.tap(applyButton);
      await tester.pumpAndSettle();

      // Navigator를 통해 신청 확인 화면으로 이동
      expect(find.text('이 일자리를 신청할까요?'), findsOneWidget);

      // 신청하기 탭
      await tester.tap(find.text('신청하기'));
      await tester.pumpAndSettle();

      // 성공 화면 확인
      expect(find.text('근무가 확정됐어요!'), findsOneWidget);

      // 홈으로 돌아가기 탭
      await tester.tap(find.text('홈으로 돌아가기'));
      await tester.pumpAndSettle();

      expect(find.byType(AppFrame), findsOneWidget);
    });

    testWidgets('3. AI 일자리 도우미 자연어 검색 흐름', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('카카오로 로그인'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('일자리 찾기').last);
      await tester.pumpAndSettle();

      // 목록 위에 떠 있는 음성 검색 버튼 탭
      await tester.tap(find.byKey(voiceSearchButtonKey));
      await tester.pumpAndSettle();

      // AI 바텀시트 열림 확인
      expect(find.text('어떤 일을 찾으세요?'), findsOneWidget);

      // 제안 문구 탭 -> filter 변경 및 닫힘
      final availableOnlySuggestion = find.text('제가 신청할 수 있는 일만 보여줘');
      await tester.ensureVisible(availableOnlySuggestion);
      await tester.tap(availableOnlySuggestion);
      await tester.pumpAndSettle();

      // 바텀시트가 닫혔는지 확인
      expect(find.text('어떤 일을 찾으세요?'), findsNothing);
      expect(find.byType(AppFrame), findsOneWidget);
    });
  });
}

class _MemoryInterestDistrictRepository implements InterestDistrictRepository {
  final _districts = <InterestDistrict>[];

  @override
  Future<List<InterestDistrict>> getInterestDistricts({
    required int memberId,
  }) async {
    return List.unmodifiable(_districts);
  }

  @override
  Future<InterestDistrict> addInterestDistrict({
    required int memberId,
    required DistrictOption district,
  }) async {
    final existing = _districts.where(
      (savedDistrict) => savedDistrict.sigunguCode == district.sigunguCode,
    );
    if (existing.isNotEmpty) return existing.first;

    final savedDistrict = InterestDistrict(
      id: _districts.length + 1,
      sigunguCode: district.sigunguCode,
      sido: district.sido,
      sigungu: district.sigungu,
    );
    _districts.add(savedDistrict);
    return savedDistrict;
  }

  @override
  Future<void> deleteInterestDistrict({required int id}) async {
    _districts.removeWhere((district) => district.id == id);
  }
}
