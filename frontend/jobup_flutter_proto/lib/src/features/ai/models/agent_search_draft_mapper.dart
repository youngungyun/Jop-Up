import '../../jobs/models/job_search_filters.dart';
import 'agent_search_draft.dart';

extension AgentSearchDraftQuery on AgentSearchDraft {
  /// 대화로 모은 조건을 공고 목록 조회 조건으로 옮긴다.
  ///
  /// 에이전트(Spring·FastAPI 어느 쪽도)는 공고를 스스로 조회하지 않는다.
  /// `SHOW_JOB_RESULTS`를 받으면 프론트가 이 조건으로 직접 조회해야 한다.
  ///
  /// [AgentSearchDraft.sigunguCode]는 옮기지 않는다. `/api/job-posts/feed`가
  /// 해당 파라미터를 받지 않고 항상 회원의 관심지역 전체로 검색하기 때문이다.
  /// 사용자가 대화에서 지역 하나를 골라도 지금은 좁혀지지 않는다(백엔드에
  /// 파라미터 추가 요청 필요).
  JobSearchFilters toJobSearchFilters() => JobSearchFilters(
    keyword: jobKeywords.isEmpty ? null : jobKeywords.join(' '),
    workConditionIds: workConditionIds,
    certificationIds: certificationIds,
    workStartFrom: workStartFrom,
    workStartTo: workStartTo,
    workStartTimeFrom: workStartTimeFrom,
    workStartTimeTo: workStartTimeTo,
    summary: _summary(),
  );

  /// 결과 화면에 "이런 조건으로 찾았어요"라고 보여줄 문구.
  ///
  /// [AgentSearchDraft.districtName]은 일부러 넣지 않는다. 위 설명대로 지역은
  /// 실제로 좁혀지지 않는데 칩으로 보여주면 "북구만 골랐는데 왜 다른 구 공고가
  /// 나오냐"가 된다. 없는 조건을 안 보여주는 쪽이 덜 틀리다.
  /// `/api/job-posts/feed`에 `sigunguCode`가 생기면 다시 넣는다.
  List<String> _summary() => [
    if (jobKeywords.isNotEmpty) jobKeywords.join(', '),
    ?_dateLabel(),
    if (workTime case final time? when time.isNotEmpty) time,
  ];

  /// `workStartTo`는 제외 기준이라 하루를 빼야 사람이 읽는 마지막 날이 된다.
  String? _dateLabel() {
    final from = DateTime.tryParse(workStartFrom ?? '');
    if (from == null) return null;
    final to = DateTime.tryParse(workStartTo ?? '');
    final start = '${from.month}월 ${from.day}일';
    if (to == null) return '$start부터';

    final last = to.subtract(const Duration(days: 1));
    if (last.year == from.year &&
        last.month == from.month &&
        last.day == from.day) {
      return start;
    }
    return '$start~${last.month}월 ${last.day}일';
  }
}
