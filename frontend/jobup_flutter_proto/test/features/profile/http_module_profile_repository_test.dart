import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/http_module_profile_repository.dart';

void main() {
  test('내 통합 프로필을 한 번에 조회하고 각 모듈을 파싱한다', () async {
    final apiClient = _ProfileApiClient();
    final repository = HttpModuleProfileRepository(apiClient: apiClient);

    final profile = await repository.getMyProfile();

    expect(apiClient.lastPath, '/api/profile/me');
    expect(profile.introduction, '성실하게 일합니다.');
    expect(profile.certificates.single.name, '운전면허');
    expect(profile.workExperiences.single.periodLabel, '1년 6개월');
    expect(profile.preferredWorkTimes.single.details, '평일 오전');
    expect(profile.preferredWorkConditions.single.details, '서서 하는 일');
  });
}

class _ProfileApiClient implements ApiClient {
  String? lastPath;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    lastPath = path;
    return const ApiResponse(
      statusCode: 200,
      headers: {},
      data: {
        'introduction': {'introduction': '성실하게 일합니다.'},
        'certificationList': [
          {'certificationId': 1, 'name': '운전면허', 'verifyStatus': 'VERIFIED'},
        ],
        'experienceList': [
          {'experienceId': 2, 'details': '마트 진열', 'workMonth': 18},
        ],
        'preferWorkTimeList': [
          {'workTimeId': 3, 'code': 'MORNING', 'details': '평일 오전'},
        ],
        'preferWorkConditionList': [
          {'workConditionId': 4, 'code': 'STANDING', 'details': '서서 하는 일'},
        ],
      },
    );
  }

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> post(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
