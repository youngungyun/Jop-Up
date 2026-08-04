@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/debug/employer_job_posting_flow_test.dart --run-skipped')
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jobup_flutter_proto/src/features/employer/data/job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/employer_home_page.dart';
import 'package:jobup_flutter_proto/src/features/employer/models/job_posting.dart';
import 'package:jobup_flutter_proto/src/features/employer/providers/employer_job_posting_providers.dart';
import 'package:jobup_flutter_proto/src/shared/widgets/common_widgets.dart';

import 'debug_test_harness.dart';

void main() {
  group('EmployerHomePage 목록 상태', () {
    testWidgets('공고가 없으면 빈 상태 문구를 보여준다', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            jobPostingRepositoryProvider.overrideWithValue(_EmptyRepository()),
          ],
          child: const MaterialApp(home: EmployerHomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('아직 등록한 공고가 없어요'), findsOneWidget);
      expectNoFlutterException(tester, step: '빈 상태 렌더링');
    });

    testWidgets('로딩 중에는 스피너를 보여준다', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            jobPostingRepositoryProvider.overrideWithValue(
              _NeverCompletingRepository(),
            ),
          ],
          child: const MaterialApp(home: EmployerHomePage()),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('조회 실패 시 오류와 다시 시도 버튼을 보여주고, 재시도하면 복구된다', (tester) async {
      final repository = _FlakyOnceRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            jobPostingRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: EmployerHomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('공고 목록을 불러오지 못했어요.'), findsOneWidget);

      await tester.tap(find.text('다시 시도'));
      await tester.pumpAndSettle();

      expect(find.text('공고 목록을 불러오지 못했어요.'), findsNothing);
      expect(find.text('아직 등록한 공고가 없어요'), findsOneWidget);
    });
  });

  group('고용주 공고 등록/관리 전체 흐름', () {
    testWidgets('가입 후 공고를 등록하고 목록/상세까지 완료한다', (tester) async {
      await pumpDebugAppAsEmployer(tester);

      expect(find.text('구인자 홈'), findsOneWidget);
      expect(find.text('송정동 반찬가게 포장 보조'), findsOneWidget);

      await debugStep(tester, '공고 등록 화면 열기', () async {
        await tester.tap(find.text('공고 등록'));
      });

      // 성별·연령 조건 입력란은 요구사항상 존재하면 안 된다.
      expect(find.textContaining('성별'), findsNothing);
      expect(find.textContaining('나이'), findsNothing);
      expect(find.textContaining('연령'), findsNothing);

      // find.text()는 ListView의 뷰포트에 실제로 페인트된 항목만 찾는다(캐시에만
      // 있고 화면 밖이면 "offstage" 취급). 그래서 "근무 내용"은 지금 화면에
      // 보이는 채로 직접 입력을 지웠다 확인하고,
      await debugStep(tester, '근무 내용 빈 값 검증 오류 표시', () async {
        await tester.enterText(
          find.byKey(const Key('employer-form-title')),
          'x',
        );
        await tester.enterText(
          find.byKey(const Key('employer-form-title')),
          '',
        );
      });
      expect(find.text('근무 내용을 입력해 주세요.'), findsOneWidget);

      await scrollTo(
        tester,
        find.byKey(const Key('employer-form-submit')),
      );
      await debugStep(tester, '빈 폼 제출 시 검증 오류 표시', () async {
        await tester.tap(find.byKey(const Key('employer-form-submit')));
      });
      // 나머지 필드들은 제출 버튼(맨 아래)에서 각자 위치로 화면을 되돌려가며
      // 하나씩 확인한다 — 한 화면에 전부 같이 보이지 않을 수 있다.
      await scrollTo(tester, find.text('모집 마감 일시를 선택해 주세요.'), delta: -300);
      expect(find.text('모집 마감 일시를 선택해 주세요.'), findsOneWidget);
      await scrollTo(tester, find.text('근무 종료 일시를 선택해 주세요.'), delta: -300);
      expect(find.text('근무 종료 일시를 선택해 주세요.'), findsOneWidget);
      await scrollTo(tester, find.text('근무 시작 일시를 선택해 주세요.'), delta: -300);
      expect(find.text('근무 시작 일시를 선택해 주세요.'), findsOneWidget);

      await scrollTo(
        tester,
        find.byKey(const Key('employer-form-title')),
        delta: -300,
      );
      await tester.enterText(
        find.byKey(const Key('employer-form-title')),
        '테스트 공고 제목',
      );
      await tester.enterText(
        find.byKey(const Key('employer-form-description')),
        '테스트 상세 설명입니다',
      );

      // 모집 마감은 서버 규칙상 "지금 이후 & 근무 시작 이전"이어야 한다.
      // 실행 시각에 상관없이 항상 성립하도록 마감은 내일, 근무 시작은
      // 모레로 골라서 날짜 자체로 순서를 보장한다(시:분은 각 필드 기본값을 그대로 씀).
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final dayAfterTomorrow = DateTime.now().add(const Duration(days: 2));

      await scrollTo(tester, find.text('언제까지 지원을 받을지 선택해 주세요'));
      await debugStep(tester, '모집 마감 일시 선택', () async {
        await tester.tap(find.text('언제까지 지원을 받을지 선택해 주세요'));
        await tester.pumpAndSettle();
        await _tapCalendarDay(tester, tomorrow);
        await tester.tap(find.text('OK')); // 날짜 선택 다이얼로그 확인
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK')); // 시간 선택 다이얼로그 확인
        await tester.pumpAndSettle();
      });
      expect(find.text('언제까지 지원을 받을지 선택해 주세요'), findsNothing);

      await scrollTo(tester, find.text('시작 날짜와 시간을 선택해 주세요'));
      await debugStep(tester, '근무 시작 일시 선택', () async {
        await tester.tap(find.text('시작 날짜와 시간을 선택해 주세요'));
        await tester.pumpAndSettle();
        await _tapCalendarDay(tester, dayAfterTomorrow);
        await tester.tap(find.text('OK')); // 날짜 선택 다이얼로그 확인
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK')); // 시작 시간 선택 다이얼로그 확인
        await tester.pumpAndSettle();
      });
      expect(find.text('시작 날짜와 시간을 선택해 주세요'), findsNothing);

      await scrollTo(tester, find.text('종료 날짜와 시간을 선택해 주세요'));
      await debugStep(tester, '근무 종료 일시 선택', () async {
        await tester.tap(find.text('종료 날짜와 시간을 선택해 주세요'));
      });
      await tester.tap(find.text('OK')); // 종료 날짜 선택 다이얼로그 확인 (기본값: 시작 날짜)
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK')); // 종료 시간 선택 다이얼로그 확인 (시작 +4시간 기본값)
      await tester.pumpAndSettle();
      expect(find.text('종료 날짜와 시간을 선택해 주세요'), findsNothing);

      await scrollTo(tester, find.byKey(const Key('employer-form-location')));
      await tester.enterText(
        find.byKey(const Key('employer-form-location')),
        '하남산단',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('광주광역시 광산구 하남산단6번로 100'));
      await tester.pumpAndSettle();

      await scrollTo(tester, find.byKey(const Key('employer-form-pay-amount')));
      await tester.enterText(
        find.byKey(const Key('employer-form-pay-amount')),
        '15000',
      );

      await scrollTo(tester, find.byKey(const Key('employer-form-capacity')));
      await tester.enterText(
        find.byKey(const Key('employer-form-capacity')),
        '2',
      );

      await scrollTo(
        tester,
        find.byKey(const Key('employer-form-submit')),
      );
      await debugStep(tester, '확인 화면으로 이동', () async {
        await tester.tap(find.byKey(const Key('employer-form-submit')));
      });
      expect(find.text('이 내용으로 등록할까요?'), findsOneWidget);
      expect(find.text('테스트 공고 제목'), findsOneWidget);

      // 종료 날짜를 따로 고르지 않았으므로 시작 날짜가 그대로 기본값으로
      // 쓰여서, 일시 표시가 같은 날짜를 두 번 반복하지 않고 시간만 이어져야 한다.
      final workTimeRow = tester
          .widgetList<InfoRow>(find.byType(InfoRow))
          .firstWhere((row) => row.label == '일시');
      expect(workTimeRow.value.contains('~'), isTrue);
      expect('년'.allMatches(workTimeRow.value).length, 1);

      await debugStep(tester, '공고 등록 확정', () async {
        await tester.tap(find.text('이대로 등록하기'));
      });
      expect(find.text('공고가 등록됐어요!'), findsOneWidget);

      await debugStep(tester, '목록으로 복귀', () async {
        await tester.tap(find.text('내 공고 목록으로'));
      });
      expect(find.text('테스트 공고 제목'), findsOneWidget);

      await debugStep(tester, '새 공고 상세 열기', () async {
        await tester.tap(find.text('테스트 공고 제목'));
      });
      expect(find.text('아직 확정된 근로자가 없어요.'), findsOneWidget);
      expect(find.text('모집중'), findsOneWidget);
      // 마감 버튼은 더 이상 없다 — 모집 마감기한이 지나면 서버가 자동으로 마감한다.
      expect(find.text('공고 마감'), findsNothing);
    });

    testWidgets('확정자가 있는 공고는 상세에서 확정자 명단을 보여준다', (tester) async {
      await pumpDebugAppAsEmployer(tester);

      await debugStep(tester, '확정자 있는 공고 상세 열기', () async {
        await tester.tap(find.text('송정동 반찬가게 포장 보조'));
      });

      expect(find.text('확정자 명단 (2명)'), findsOneWidget);
      expect(find.text('김영희'), findsOneWidget);
      // 명단 두 번째 사람은 접힘선 아래라 굴려야 만들어진다.
      await scrollTo(tester, find.text('이철수'));
      expect(find.text('이철수'), findsOneWidget);
    });

    testWidgets('공고 취소도 확인 다이얼로그를 거쳐 반영된다', (tester) async {
      await pumpDebugAppAsEmployer(tester);

      await debugStep(tester, '공고 상세 열기', () async {
        await tester.tap(find.text('수완동 마트 진열 보조'));
      });

      await debugStep(tester, '공고 취소 시도', () async {
        await scrollTo(tester, find.text('공고 취소'));
        await tester.tap(find.text('공고 취소'));
      });
      expect(find.text('공고를 취소할까요?'), findsOneWidget);

      await debugStep(tester, '취소 확인', () async {
        await tester.tap(find.text('네, 진행할게요'));
      });
      expect(find.text('취소된 공고예요.'), findsOneWidget);
      expect(find.text('공고 취소'), findsNothing);
    });

    testWidgets('취소 확인 다이얼로그에서 되돌리면 상태가 그대로 유지된다', (tester) async {
      await pumpDebugAppAsEmployer(tester);

      await debugStep(tester, '공고 상세 열기', () async {
        await tester.tap(find.text('수완동 마트 진열 보조'));
      });
      await scrollTo(tester, find.text('공고 취소'));
      await tester.tap(find.text('공고 취소'));
      await tester.pumpAndSettle();

      await debugStep(tester, '취소 다이얼로그 취소', () async {
        await tester.tap(find.text('아니요'));
      });

      expect(find.text('공고 취소'), findsOneWidget);
      expect(find.text('모집중'), findsOneWidget);
    });
  });

  group('접근성', () {
    testWidgets('고용주 홈 화면의 터치 대상이 Android 최소 크기를 충족한다', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpDebugAppAsEmployer(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    });
  });
}

/// 열려 있는 DatePicker 달력에서 [target] 날짜의 칸을 탭한다. 실행 시각이
/// 월말이라 [target]이 현재 보이는 달에 없으면 "다음 달"로 한 번 넘긴다.
Future<void> _tapCalendarDay(WidgetTester tester, DateTime target) async {
  final now = DateTime.now();
  if (target.year != now.year || target.month != now.month) {
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('${target.day}').last);
  await tester.pumpAndSettle();
}

class _EmptyRepository implements JobPostingRepository {
  @override
  Future<List<JobPosting>> getMyJobPostings() async => const [];

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> closeJobPosting(String id) => throw UnimplementedError();

  @override
  Future<JobPosting> cancelJobPosting(String id) => throw UnimplementedError();
}

class _NeverCompletingRepository implements JobPostingRepository {
  @override
  Future<List<JobPosting>> getMyJobPostings() =>
      Completer<List<JobPosting>>().future;

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> closeJobPosting(String id) => throw UnimplementedError();

  @override
  Future<JobPosting> cancelJobPosting(String id) => throw UnimplementedError();
}

class _FlakyOnceRepository implements JobPostingRepository {
  bool _first = true;

  @override
  Future<List<JobPosting>> getMyJobPostings() async {
    if (_first) {
      _first = false;
      throw StateError('네트워크 오류');
    }
    return const [];
  }

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) =>
      throw UnimplementedError();

  @override
  Future<JobPosting> closeJobPosting(String id) => throw UnimplementedError();

  @override
  Future<JobPosting> cancelJobPosting(String id) => throw UnimplementedError();
}
