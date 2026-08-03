import '../models/job_posting.dart';

/// 고용주 공고 CRUD의 계약. 실제 API가 준비되면 이 인터페이스를 구현하는
/// HTTP 기반 Repository로 교체하고, Provider의 바인딩만 바꾸면 된다.
///
/// 자격 충족 여부나 확정 상태 판정은 서버 책임이며, 이 인터페이스의
/// 구현체는 서버(또는 Mock)가 내려준 결과를 그대로 반환해야 한다.
abstract interface class JobPostingRepository {
  Future<List<JobPosting>> getMyJobPostings();

  Future<JobPosting> createJobPosting(JobPostingDraft draft);

  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft);

  Future<JobPosting> closeJobPosting(String id);

  Future<JobPosting> cancelJobPosting(String id);
}
