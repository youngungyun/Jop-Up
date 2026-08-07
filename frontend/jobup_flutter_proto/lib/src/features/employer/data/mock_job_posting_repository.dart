import 'package:flutter/foundation.dart';

import '../models/job_posting.dart';
import 'job_posting_repository.dart';
import 'mock_job_postings.dart';

/// 백엔드가 준비되기 전까지 사용하는 인메모리 Mock 구현.
/// 모든 요청에 짧은 지연을 넣어 로딩 상태를 실제처럼 재현하고,
/// 각 동작을 `debugPrint`로 남겨 디버깅 시 요청/결과를 바로 추적할 수 있게 한다.
class MockJobPostingRepository implements JobPostingRepository {
  MockJobPostingRepository() : _postings = List.of(seedJobPostings);

  final List<JobPosting> _postings;

  @override
  Future<List<JobPosting>> getMyJobPostings() async {
    debugPrint('[Employer] 공고 목록 조회 (${_postings.length}건)');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return List.unmodifiable(_postings);
  }

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) async {
    debugPrint('[Employer] 공고 생성 요청: ${draft.title}');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final posting = JobPosting(
      id: 'jp-${DateTime.now().microsecondsSinceEpoch}',
      title: draft.title,
      description: draft.description,
      workStartAt: draft.workStartAt,
      workEndAt: draft.workEndAt,
      location: draft.location,
      payAmount: draft.payAmount,
      capacity: draft.capacity,
      status: JobPostingStatus.recruiting,
      requiredQualification: draft.requiredQualification,
      minTrustScore: draft.minTrustScore,
    );
    _postings.insert(0, posting);
    debugPrint('[Employer] 공고 생성 완료: ${posting.id}');
    return posting;
  }

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) async {
    final index = _postings.indexWhere((posting) => posting.id == id);
    if (index == -1) throw StateError('공고를 찾을 수 없습니다: $id');
    final current = _postings[index];
    final updated = JobPosting(
      id: id,
      title: draft.title,
      description: draft.description,
      workStartAt: draft.workStartAt,
      workEndAt: draft.workEndAt,
      location: draft.location,
      payAmount: draft.payAmount,
      capacity: draft.capacity,
      status: current.status,
      applicationDeadline: draft.applicationDeadline,
      addressBase: draft.location,
      bcode: draft.bcode,
      sigunguCode: draft.sigunguCode,
      sido: draft.sido,
      sigungu: draft.sigungu,
      requiredQualification: draft.requiredQualification,
      minTrustScore: draft.minTrustScore,
      confirmedApplicants: current.confirmedApplicants,
    );
    _postings[index] = updated;
    return updated;
  }

  @override
  Future<List<ConfirmedApplicant>> getConfirmedApplicants(
    String jobPostingId,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final index = _postings.indexWhere((posting) => posting.id == jobPostingId);
    if (index == -1) return const [];
    return List.unmodifiable(_postings[index].confirmedApplicants);
  }

  @override
  Future<JobPosting> closeJobPosting(String id) =>
      _transition(id, JobPostingStatus.closed, '마감');

  @override
  Future<JobPosting> cancelJobPosting(String id) =>
      _transition(id, JobPostingStatus.canceled, '취소');

  Future<JobPosting> _transition(
    String id,
    JobPostingStatus target,
    String label,
  ) async {
    debugPrint('[Employer] 공고 $label 요청: $id');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final index = _postings.indexWhere((posting) => posting.id == id);
    if (index == -1) {
      debugPrint('[Employer] 공고 $label 실패: $id 를 찾을 수 없음');
      throw StateError('공고를 찾을 수 없습니다: $id');
    }
    final current = _postings[index];
    if (current.status == target || !current.status.isCancelable) {
      // 이미 목표 상태이거나 종착(취소) 상태인 경우. 서버도 멱등하게 처리하므로
      // 상태를 바꾸지 않고 현재 값을 그대로 돌려준다.
      debugPrint(
        '[Employer] 공고 $label 무시: 이미 ${current.status.label} 상태 ($id)',
      );
      return current;
    }
    final updated = current.copyWith(status: target);
    _postings[index] = updated;
    debugPrint('[Employer] 공고 $label 완료: $id');
    return updated;
  }
}
