import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/address/data/http_district_repository.dart';

void main() {
  test('시군구 검색은 districts API를 사용하고 상세 주소 없이 파싱한다', () async {
    final apiClient = _DistrictApiClient();
    final repository = HttpDistrictRepository(apiClient: apiClient);

    final districts = await repository.search(keyword: '광산');

    expect(apiClient.lastPath, '/api/districts');
    expect(apiClient.lastQuery, {'keyword': '광산'});
    expect(districts, hasLength(1));
    expect(districts.single.sigunguCode, '29200');
    expect(districts.single.label, '전남광주통합특별시 광산구');
  });
}

class _DistrictApiClient implements ApiClient {
  String? lastPath;
  Map<String, Object?>? lastQuery;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    lastPath = path;
    lastQuery = query;
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: [
        {'sigunguCode': '29200', 'sido': '전남광주통합특별시', 'sigungu': '광산구'},
      ],
      headers: {},
    );
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();
}
