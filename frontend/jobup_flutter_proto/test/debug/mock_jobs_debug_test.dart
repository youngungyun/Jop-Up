import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_jobs.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';

void main() {
  group('일자리 목 데이터 무결성', () {
    test('필수 표시 값이 비어 있지 않다', () {
      expect(jobs, isNotEmpty);

      for (final job in jobs) {
        expect(job.title.trim(), isNotEmpty, reason: 'title');
        expect(job.place.trim(), isNotEmpty, reason: '${job.title}: place');
        expect(job.task.trim(), isNotEmpty, reason: '${job.title}: task');
        expect(job.time.trim(), isNotEmpty, reason: '${job.title}: time');
        expect(
          job.pay,
          matches(RegExp(r'^\d{1,3}(,\d{3})*원$')),
          reason: '${job.title}: pay 형식',
        );
        expect(
          job.district,
          contains('광산구'),
          reason: '${job.title}: 등록 주소 기반 행정구역',
        );
        expect(job.recruitCount, greaterThan(0), reason: job.title);
        expect(job.qualifications, isNotEmpty, reason: job.title);
        expect(job.employerDisplayName, isNotEmpty, reason: job.title);
      }
    });

    test('식별 값과 필터 조건이 일관된다', () {
      final titles = jobs.map((job) => job.title).toSet();
      expect(titles.length, jobs.length, reason: '일자리 제목은 중복되면 안 됩니다.');

      for (final job in jobs) {
        expect(job.remainingSlots, greaterThan(0), reason: job.title);
        expect(job.filters, contains(JobFilter.all), reason: job.title);
      }

      final filterLabels = JobFilter.values
          .map((filter) => filter.label)
          .toSet();
      expect(
        filterLabels.length,
        JobFilter.values.length,
        reason: '필터 라벨은 서로 달라야 합니다.',
      );
    });
  });
}
