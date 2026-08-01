import '../models/work_preference_option.dart';

/// 근무 가능 시간대와 희망 근무 조건의 카탈로그 조회·선호 항목 조회·저장을 담당한다.
///
/// 저장은 서버가 전달한 ID 목록으로 **전체 교체**하므로, 같은 요청을 다시 보내도
/// 결과가 같다. 빈 목록을 보내면 전체 해제된다.
abstract interface class WorkPreferenceRepository {
  Future<List<WorkPreferenceOption>> getWorkTimeCatalog();

  Future<List<WorkPreferenceOption>> getMyWorkTimes();

  Future<void> saveWorkTimes(List<int> workTimeIds);

  Future<List<WorkPreferenceOption>> getWorkConditionCatalog();

  Future<List<WorkPreferenceOption>> getMyWorkConditions();

  Future<void> saveWorkConditions(List<int> workConditionIds);
}
