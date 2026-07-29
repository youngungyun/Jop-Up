import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/address/data/http_interest_district_repository.dart';
import 'package:jobup_flutter_proto/src/features/address/models/address.dart';

void main() {
  test('회원 관심 지역 목록을 조회하고 응답을 파싱한다', () async {
    final apiClient = _InterestDistrictApiClient();
    final repository = HttpInterestDistrictRepository(apiClient: apiClient);

    final districts = await repository.getInterestDistricts(memberId: 1);

    expect(apiClient.lastMethod, 'GET');
    expect(apiClient.lastPath, '/api/interest-districts');
    expect(apiClient.lastQuery, {'memberId': 1});
    expect(districts, hasLength(1));
    expect(districts.single.id, 7);
    expect(districts.single.label, '광주광역시 광산구');
  });

  test('주소 검색 응답의 행정구역 필드를 그대로 등록 요청에 사용한다', () async {
    final apiClient = _InterestDistrictApiClient();
    final repository = HttpInterestDistrictRepository(apiClient: apiClient);
    const address = AddressSuggestion(
      roadAddress: '광주광역시 광산구 하남산단6번로 100',
      jibunAddress: '광주광역시 광산구 하남동 1234',
      zipCode: '62224',
      bcode: '2920011000',
      sigunguCode: '29200',
      sido: '광주광역시',
      sigungu: '광산구',
    );

    final district = await repository.addInterestDistrict(
      memberId: 1,
      address: address,
    );

    expect(apiClient.lastMethod, 'POST');
    expect(apiClient.lastPath, '/api/interest-districts');
    expect(apiClient.lastBody, {
      'memberId': 1,
      'sigunguCode': '29200',
      'sido': '광주광역시',
      'sigungu': '광산구',
    });
    expect(district.id, 7);
  });

  test('관심 지역 응답 id로 삭제한다', () async {
    final apiClient = _InterestDistrictApiClient();
    final repository = HttpInterestDistrictRepository(apiClient: apiClient);

    await repository.deleteInterestDistrict(id: 7);

    expect(apiClient.lastMethod, 'DELETE');
    expect(apiClient.lastPath, '/api/interest-districts/7');
  });
}

class _InterestDistrictApiClient implements ApiClient {
  String? lastMethod;
  String? lastPath;
  Map<String, Object?>? lastQuery;
  Object? lastBody;

  static const _district = {
    'id': 7,
    'sigunguCode': '29200',
    'sido': '광주광역시',
    'sigungu': '광산구',
  };

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    lastQuery = query;
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: [_district],
      headers: {},
    );
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    return const ApiResponse(
      statusCode: HttpStatus.created,
      data: _district,
      headers: {},
    );
  }

  @override
  Future<ApiResponse> delete(String path, {Object? body}) async {
    lastMethod = 'DELETE';
    lastPath = path;
    lastBody = body;
    return const ApiResponse(
      statusCode: HttpStatus.noContent,
      data: null,
      headers: {},
    );
  }

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
