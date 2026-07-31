import '../models/work_preference_option.dart';
import 'work_preference_repository.dart';

/// 서버 없이 화면과 흐름을 확인할 때 쓰는 Mock.
///
/// 카탈로그 값은 백엔드 마스터 데이터(`V5__insert_work_condition_and_work_time.sql`)와
/// 같은 순서·문구를 사용한다. 저장은 전체 교체 방식이므로 메모리에서도 같게 동작한다.
class MockWorkPreferenceRepository implements WorkPreferenceRepository {
  MockWorkPreferenceRepository({
    Set<int>? selectedWorkTimeIds,
    Set<int>? selectedWorkConditionIds,
  }) : _selectedWorkTimeIds = {...?selectedWorkTimeIds},
       _selectedWorkConditionIds = {...?selectedWorkConditionIds};

  static const _workTimeCatalog = [
    WorkPreferenceOption(
      id: 1,
      code: 'WEEKDAY_DAWN',
      details: '평일 심야 (00시~06시)',
    ),
    WorkPreferenceOption(
      id: 2,
      code: 'WEEKDAY_MORNING',
      details: '평일 오전 (06시~12시)',
    ),
    WorkPreferenceOption(
      id: 3,
      code: 'WEEKDAY_AFTERNOON',
      details: '평일 오후 (12시~18시)',
    ),
    WorkPreferenceOption(
      id: 4,
      code: 'WEEKDAY_EVENING',
      details: '평일 저녁 (18시~24시)',
    ),
    WorkPreferenceOption(
      id: 5,
      code: 'SATURDAY_DAWN',
      details: '토요일 심야 (00시~06시)',
    ),
    WorkPreferenceOption(
      id: 6,
      code: 'SATURDAY_MORNING',
      details: '토요일 오전 (06시~12시)',
    ),
    WorkPreferenceOption(
      id: 7,
      code: 'SATURDAY_AFTERNOON',
      details: '토요일 오후 (12시~18시)',
    ),
    WorkPreferenceOption(
      id: 8,
      code: 'SATURDAY_EVENING',
      details: '토요일 저녁 (18시~24시)',
    ),
    WorkPreferenceOption(
      id: 9,
      code: 'SUNDAY_DAWN',
      details: '일요일 심야 (00시~06시)',
    ),
    WorkPreferenceOption(
      id: 10,
      code: 'SUNDAY_MORNING',
      details: '일요일 오전 (06시~12시)',
    ),
    WorkPreferenceOption(
      id: 11,
      code: 'SUNDAY_AFTERNOON',
      details: '일요일 오후 (12시~18시)',
    ),
    WorkPreferenceOption(
      id: 12,
      code: 'SUNDAY_EVENING',
      details: '일요일 저녁 (18시~24시)',
    ),
  ];

  static const _workConditionCatalog = [
    WorkPreferenceOption(id: 1, code: 'STANDING', details: '서서 하는 일'),
    WorkPreferenceOption(id: 2, code: 'HEAVY_LIFTING', details: '무거운 짐 나르기'),
    WorkPreferenceOption(id: 3, code: 'CUSTOMER_SERVICE', details: '손님 응대'),
    WorkPreferenceOption(id: 4, code: 'CLEANING', details: '청소 및 정리 업무'),
    WorkPreferenceOption(id: 5, code: 'OUTDOOR', details: '야외 근무'),
    WorkPreferenceOption(id: 6, code: 'DRIVING', details: '운전 필요'),
  ];

  final Set<int> _selectedWorkTimeIds;
  final Set<int> _selectedWorkConditionIds;

  @override
  Future<List<WorkPreferenceOption>> getWorkTimeCatalog() async =>
      _workTimeCatalog;

  @override
  Future<List<WorkPreferenceOption>> getMyWorkTimes() async =>
      _selected(_workTimeCatalog, _selectedWorkTimeIds);

  @override
  Future<void> saveWorkTimes(List<int> workTimeIds) async {
    _selectedWorkTimeIds
      ..clear()
      ..addAll(workTimeIds);
  }

  @override
  Future<List<WorkPreferenceOption>> getWorkConditionCatalog() async =>
      _workConditionCatalog;

  @override
  Future<List<WorkPreferenceOption>> getMyWorkConditions() async =>
      _selected(_workConditionCatalog, _selectedWorkConditionIds);

  @override
  Future<void> saveWorkConditions(List<int> workConditionIds) async {
    _selectedWorkConditionIds
      ..clear()
      ..addAll(workConditionIds);
  }

  /// 서버와 마찬가지로 카탈로그에 없는 ID는 무시하고 카탈로그 순서를 유지한다.
  List<WorkPreferenceOption> _selected(
    List<WorkPreferenceOption> catalog,
    Set<int> selectedIds,
  ) => catalog
      .where((option) => selectedIds.contains(option.id))
      .toList(growable: false);
}
