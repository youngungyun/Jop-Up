import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/http_work_preference_repository.dart';

void main() {
  test('근무 시간 카탈로그는 전역 목록 API에서 서버 순서대로 읽는다', () async {
    final apiClient = _WorkPreferenceApiClient();
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    final options = await repository.getWorkTimeCatalog();

    expect(apiClient.getPaths, ['/api/work-time']);
    expect(
      options.map((option) => option.id).toList(),
      [1, 2],
      reason: '서버가 sortOrder로 정렬해 주므로 순서를 그대로 유지해야 한다',
    );
    expect(options.first.code, 'WEEKDAY_DAWN');
    expect(options.first.details, '평일 심야 (00시~06시)');
  });

  test('선택한 근무 시간은 프로필 API에서 읽는다', () async {
    final apiClient = _WorkPreferenceApiClient();
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    await repository.getMyWorkTimes();

    expect(apiClient.getPaths, ['/api/profile/me/work-time']);
  });

  test('근무 조건은 workConditionId 키로 파싱한다', () async {
    final apiClient = _WorkPreferenceApiClient();
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    final options = await repository.getWorkConditionCatalog();

    expect(apiClient.getPaths, ['/api/work-condition']);
    expect(options.map((option) => option.id).toList(), [3, 4]);
    expect(options.first.details, '서서 하는 일');
  });

  test('근무 시간 저장은 ID 목록을 PUT으로 전체 교체한다', () async {
    final apiClient = _WorkPreferenceApiClient();
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    await repository.saveWorkTimes([2, 4]);

    expect(apiClient.lastPutPath, '/api/profile/me/work-time');
    expect(apiClient.lastPutBody, {
      'workTimeIds': [2, 4],
    });
  });

  test('근무 조건 저장은 빈 목록도 그대로 보내 전체 해제를 표현한다', () async {
    final apiClient = _WorkPreferenceApiClient();
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    await repository.saveWorkConditions(const []);

    expect(apiClient.lastPutPath, '/api/profile/me/work-condition');
    expect(apiClient.lastPutBody, {'workConditionIds': <int>[]});
  });

  test('응답이 목록이 아니면 빈 목록으로 처리한다', () async {
    final apiClient = _WorkPreferenceApiClient(data: null);
    final repository = HttpWorkPreferenceRepository(apiClient: apiClient);

    expect(await repository.getWorkTimeCatalog(), isEmpty);
  });
}

class _WorkPreferenceApiClient implements ApiClient {
  _WorkPreferenceApiClient({this.data = _defaultData});

  static const _defaultData = <Object?>[
    {'workTimeId': 1, 'code': 'WEEKDAY_DAWN', 'details': '평일 심야 (00시~06시)'},
    {'workTimeId': 2, 'code': 'WEEKDAY_MORNING', 'details': '평일 오전 (06시~12시)'},
    {'workConditionId': 3, 'code': 'STANDING', 'details': '서서 하는 일'},
    {'workConditionId': 4, 'code': 'CLEANING', 'details': '청소 및 정리 업무'},
  ];

  final Object? data;
  final List<String> getPaths = [];
  String? lastPutPath;
  Object? lastPutBody;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    getPaths.add(path);
    final payload = data;
    if (payload is! List<Object?>) {
      return ApiResponse(statusCode: HttpStatus.ok, data: payload, headers: {});
    }
    // 시간 응답과 조건 응답은 ID 키가 달라서, 요청 경로에 맞는 항목만 돌려준다.
    final idKey = path.contains('work-condition')
        ? 'workConditionId'
        : 'workTimeId';
    return ApiResponse(
      statusCode: HttpStatus.ok,
      data: payload
          .whereType<Map<String, Object?>>()
          .where((item) => item.containsKey(idKey))
          .toList(),
      headers: const {},
    );
  }

  @override
  Future<ApiResponse> put(String path, {Object? body}) async {
    lastPutPath = path;
    lastPutBody = body;
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: null,
      headers: {},
    );
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();
}
