import '../models/job_posting.dart';

/// [MockJobPostingRepository]의 초기 시드 데이터.
/// 확정자가 있는 공고와 없는 공고를 하나씩 포함해 목록/상세 화면의
/// 빈 상태·채워진 상태를 모두 화면 확인만으로 재현할 수 있게 한다.
final List<JobPosting> seedJobPostings = [
  JobPosting(
    id: 'jp-seed-1',
    title: '송정동 반찬가게 포장 보조',
    description: '반찬 포장과 매대 정리를 도와주실 분을 찾습니다.',
    workStartAt: DateTime(2026, 7, 23, 14, 0),
    workEndAt: DateTime(2026, 7, 23, 18, 0),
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
        confirmedAt: DateTime(2026, 7, 20, 9, 30),
      ),
      ConfirmedApplicant(
        id: 'app-2',
        name: '이철수',
        confirmedAt: DateTime(2026, 7, 20, 11, 0),
      ),
    ],
  ),
  JobPosting(
    id: 'jp-seed-2',
    title: '수완동 마트 진열 보조',
    description: '생필품 진열과 매대 정리를 도와주실 분을 찾습니다.',
    workStartAt: DateTime(2026, 7, 25, 9, 0),
    workEndAt: DateTime(2026, 7, 25, 13, 0),
    location: '광주광역시 광산구 수완로 52번길 8',
    payType: PayType.fixed,
    payAmount: 48000,
    capacity: 2,
    status: JobPostingStatus.recruiting,
  ),
];
