import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/settlement/data/http_settlement_repository.dart';
import 'package:jobup_flutter_proto/src/features/settlement/models/settlement.dart';

void main() {
  test('최근 정산 목록을 화면용 합계와 지급 완료 내역으로 변환한다', () async {
    final apiClient = _SettlementApiClient();
    final repository = HttpSettlementRepository(apiClient: apiClient);

    final summary = await repository.getSummary();

    expect(apiClient.lastPath, '/api/settlement/me');
    expect(summary.totalPaidAmount, 78000);
    expect(summary.pendingAmount, 0);
    expect(summary.records, hasLength(2));
    expect(summary.records.first.jobTitle, '물류센터 분류');
    expect(summary.records.first.status, SettlementStatus.paid);
  });
}

class _SettlementApiClient implements ApiClient {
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
      data: [
        {'jobTitle': '물류센터 분류', 'workDate': '2026-08-01', 'amount': 50000},
        {'jobTitle': '매장 정리', 'workDate': '2026-07-30', 'amount': 28000},
      ],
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
