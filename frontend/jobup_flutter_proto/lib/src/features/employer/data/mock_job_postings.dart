import '../models/job_posting.dart';

/// [MockJobPostingRepository]의 초기 시드 데이터.
/// 확정자가 있는 공고와 없는 공고를 하나씩 포함해 목록/상세 화면의
/// 빈 상태·채워진 상태를 모두 화면 확인만으로 재현할 수 있게 한다.
///
/// 날짜는 절대값으로 박제하지 않는다 — 박제하면 시간이 지나 '근무 시작됨'
/// 상태로 굴러떨어져, 취소 버튼처럼 근무 시작 전에만 가능한 동작의
/// 테스트가 어느 날 갑자기 깨진다(실제로 26.07.30 CI에서 발생).
final List<JobPosting> seedJobPostings = [
  JobPosting(
    id: 'jp-seed-1',
    title: '송정동 반찬가게 포장 보조',
    description: '반찬 포장과 매대 정리를 도와주실 분을 찾습니다.',
    workStartAt: _daysFromNowAt(3, 14),
    workEndAt: _daysFromNowAt(3, 18),
    location: '광주광역시 광산구 송정동 12',
    payType: PayType.hourly,
    payAmount: 12000,
    capacity: 3,
    status: JobPostingStatus.recruiting,
    requiredQualification: '포장 업무 경험 우대',
    minTrustScore: 70,
    confirmedApplicants: [
      ConfirmedApplicant(
        id: 'app-1',
        name: '김영희',
        confirmedAt: _daysFromNowAt(-1, 9),
      ),
      ConfirmedApplicant(
        id: 'app-2',
        name: '이철수',
        confirmedAt: _daysFromNowAt(-1, 11),
      ),
    ],
  ),
  JobPosting(
    id: 'jp-seed-2',
    title: '수완동 마트 진열 보조',
    description: '생필품 진열과 매대 정리를 도와주실 분을 찾습니다.',
    workStartAt: _daysFromNowAt(2, 9),
    workEndAt: _daysFromNowAt(2, 13),
    location: '광주광역시 광산구 수완로 52번길 8',
    payType: PayType.fixed,
    payAmount: 48000,
    capacity: 2,
    status: JobPostingStatus.recruiting,
  ),
];

/// 오늘 기준 [days]일 뒤(음수면 전)의 [hour]시 정각.
DateTime _daysFromNowAt(int days, int hour) {
  final date = DateTime.now().add(Duration(days: days));
  return DateTime(date.year, date.month, date.day, hour, 0);
}
