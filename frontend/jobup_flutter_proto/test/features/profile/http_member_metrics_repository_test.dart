import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/profile/data/http_member_metrics_repository.dart';

void main() {
  test('신뢰 점수와 지갑 잔액을 현재 회원 기준으로 조회한다', () async {
    final apiClient = _MemberMetricsApiClient();
    final repository = HttpMemberMetricsRepository(apiClient: apiClient);

    final trustScore = await repository.getMyTrustScore();
    final walletBalance = await repository.getMyWalletBalance();

    expect(apiClient.paths, ['/api/trust/score/me', '/api/wallet/me']);
    expect(trustScore.value, 87);
    expect(trustScore.progress, 0.87);
    expect(walletBalance.value, 123400);
    expect(walletBalance.label, '123,400원');
  });
}

class _MemberMetricsApiClient implements ApiClient {
  final List<String> paths = [];

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    paths.add(path);
    return ApiResponse(
      statusCode: 200,
      headers: const {},
      data: path == '/api/trust/score/me'
          ? const {'trustScore': 87}
          : const {'balance': 123400},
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
