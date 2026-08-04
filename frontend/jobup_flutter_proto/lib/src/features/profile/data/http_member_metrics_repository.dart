import '../../../core/network/api_client.dart';
import '../models/member_metrics.dart';
import 'member_metrics_repository.dart';

class HttpMemberMetricsRepository implements MemberMetricsRepository {
  const HttpMemberMetricsRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<TrustScoreMetric> getMyTrustScore() async {
    final response = await apiClient.get('/api/trust/score/me');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const FormatException('신뢰 점수 응답 형식이 올바르지 않습니다.');
    }
    return TrustScoreMetric((data['trustScore'] as num?)?.toInt() ?? 0);
  }

  @override
  Future<WalletBalanceMetric> getMyWalletBalance() async {
    final response = await apiClient.get('/api/wallet/me');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const FormatException('지갑 잔액 응답 형식이 올바르지 않습니다.');
    }
    return WalletBalanceMetric((data['balance'] as num?)?.toInt() ?? 0);
  }

  @override
  Future<WorkCountSummaryMetric> getMyWorkCountSummary() async {
    final response = await apiClient.get('/api/record/me/summary');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const FormatException('근무 횟수 응답 형식이 올바르지 않습니다.');
    }
    return WorkCountSummaryMetric(
      workCount: (data['workCount'] as num?)?.toInt() ?? 0,
      completedWorkCount: (data['completedWorkCount'] as num?)?.toInt() ?? 0,
    );
  }
}
