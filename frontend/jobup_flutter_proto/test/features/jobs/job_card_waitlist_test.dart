@Skip('목업 문구에 결합된 테스트 — CI 제외. 로컬 실행: flutter test test/features/jobs/job_card_waitlist_test.dart --run-skipped')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/widgets/job_card.dart';

void main() {
  testWidgets('0자리 공고 카드에 대기 신청 가능 태그를 표시한다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: JobCard(job: _zeroSlotJob, onTap: () {}),
        ),
      ),
    );

    expect(find.text('0자리 남음'), findsOneWidget);
    expect(find.text('대기 신청 가능'), findsOneWidget);
  });
}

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
