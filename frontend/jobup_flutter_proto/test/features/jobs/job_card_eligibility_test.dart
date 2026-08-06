import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/job_card.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_certificate_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/mock_member_metrics_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/certificate_providers.dart';
import 'package:jobup_flutter_proto/src/features/profile/providers/member_metrics_providers.dart';
import 'package:jobup_flutter_proto/src/shared/widgets/common_widgets.dart';

/// 미충족 사유는 [WordWrapText]로 그린다. 화면 글자에는 보이지 않는 word-joiner가
/// 섞여 일반 텍스트 검색으로는 못 찾으므로, 원문을 들고 있는 위젯으로 찾는다.
Finder _reasonContaining(String text) => find.byWidgetPredicate(
  (widget) => widget is WordWrapText && widget.text.contains(text),
);

/// Mock 구직자: 신뢰 점수 92, 자격증 {1 운전면허, 2 한식조리기능사} 보유.
/// (MockCertificateRepository / MockMemberMetricsRepository 기준)
Future<void> _pumpCard(WidgetTester tester, Job job) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        certificateRepositoryProvider.overrideWithValue(
          MockCertificateRepository(),
        ),
        memberMetricsRepositoryProvider.overrideWithValue(
          const MockMemberMetricsRepository(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(body: JobCard(job: job, onTap: () {})),
      ),
    ),
  );
  // 자격증·신뢰 점수 조회(Mock async)가 끝나야 판정이 확정된다.
  await tester.pumpAndSettle();
}

Job _job({
  List<JobCertification> requiredCertifications = const [],
  int? minTrustScore,
}) => Job(
  id: 'gating-job',
  type: '분류',
  day: '오늘',
  district: '광산구 하남동',
  title: '신청 조건 테스트 공고',
  time: '오후 6:00~10:00 · 4시간',
  pay: '54,000원',
  recruitCount: 4,
  remainingSlots: 2,
  filters: const {JobFilter.all, JobFilter.available},
  place: '하남산단 6번로 12',
  task: '작은 소포를 번호별로 나누는 일이에요',
  qualifications: const [],
  requiredCertifications: requiredCertifications,
  minTrustScore: minTrustScore,
);

void main() {
  testWidgets('조건이 없는 공고는 바로 신청할 수 있다', (tester) async {
    await _pumpCard(tester, _job());

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '일 신청하기'),
    );
    expect(button.onPressed, isNotNull);
    expect(find.text('신청 조건 미충족'), findsNothing);
  });

  testWidgets('요구 자격증을 모두 보유하고 신뢰 점수도 넘으면 신청할 수 있다', (tester) async {
    await _pumpCard(
      tester,
      _job(
        requiredCertifications: const [
          JobCertification(id: 1, name: '운전면허'),
        ],
        minTrustScore: 80,
      ),
    );

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '일 신청하기'),
    );
    expect(button.onPressed, isNotNull);
    expect(find.text('신청 조건 미충족'), findsNothing);
  });

  testWidgets('보유하지 않은 자격증을 요구하면 버튼이 잠기고 사유를 보여준다', (tester) async {
    await _pumpCard(
      tester,
      _job(
        requiredCertifications: const [
          JobCertification(id: 3, name: '지게차운전기능사'),
        ],
      ),
    );

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '신청 조건 미충족'),
    );
    expect(button.onPressed, isNull);
    expect(_reasonContaining('지게차운전기능사'), findsOneWidget);
  });

  testWidgets('신뢰 점수 하한을 못 넘으면 버튼이 잠기고 사유를 보여준다', (tester) async {
    await _pumpCard(tester, _job(minTrustScore: 95));

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, '신청 조건 미충족'),
    );
    expect(button.onPressed, isNull);
    expect(_reasonContaining('95점 이상'), findsOneWidget);
  });
}
