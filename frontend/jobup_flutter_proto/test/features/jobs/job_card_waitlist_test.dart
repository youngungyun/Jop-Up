import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/job_card.dart';

void main() {
  testWidgets('0자리 공고 카드에는 대기 신청 가능 태그 없이 대기열 신청 버튼을 표시한다', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: JobCard(job: _zeroSlotJob, onTap: _noop)),
        ),
      ),
    );

    expect(find.text('0자리 남음'), findsOneWidget);
    // '대기 신청 가능' 배지는 제거됐다.
    expect(find.text('대기 신청 가능'), findsNothing);
    // 목록 카드에서도 바로 신청할 수 있는 버튼이 있고, 0자리라 대기열 문구다.
    expect(find.widgetWithText(FilledButton, '대기열 신청하기'), findsOneWidget);
  });
}

void _noop() {}

const _zeroSlotJob = Job(
  id: 'zero-slot-job',
  type: '분류',
  day: '오늘',
  district: '광산구 하남동',
  title: '대기 신청 테스트 공고',
  time: '오후 6:00~10:00 · 4시간',
  pay: '54,000원',
  recruitCount: 4,
  remainingSlots: 0,
  filters: {JobFilter.all, JobFilter.available},
  place: '하남산단 6번로 12',
  task: '작은 소포를 번호별로 나누는 일이에요',
  qualifications: ['특별한 자격 조건이 없어요'],
);
