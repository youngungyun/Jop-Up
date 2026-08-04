import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/http_profile_repository.dart';
import 'package:jobup_flutter_proto/src/features/profile/models/profile.dart';

void main() {
  test('이름 수정 API를 호출하고 로컬 프로필을 갱신한다', () async {
    final apiClient = _RecordingApiClient();
    final repository = HttpProfileRepository(
      apiClient: apiClient,
      initialProfile: const Profile(name: '기존 이름'),
    );

    await repository.updateBasicInfo(name: '새 이름');

    expect(apiClient.lastPath, '/api/member/me');
    expect(apiClient.lastBody, {'name': '새 이름'});
    expect((await repository.getProfile()).name, '새 이름');
  });
}

class _RecordingApiClient implements ApiClient {
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> put(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    return const ApiResponse(statusCode: 200, data: null, headers: {});
  }

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async => ApiResponse(
    statusCode: 200,
    data: {'name': lastBody is Map ? (lastBody as Map)['name'] : ''},
    headers: const {},
  );

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> post(String path, {Object? body}) =>
      throw UnimplementedError();
}
