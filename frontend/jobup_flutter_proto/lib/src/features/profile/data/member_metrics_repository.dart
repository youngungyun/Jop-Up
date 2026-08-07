import '../models/member_metrics.dart';

abstract interface class MemberMetricsRepository {
  Future<TrustScoreMetric> getMyTrustScore();

  Future<WalletBalanceMetric> getMyWalletBalance();

  Future<WorkCountSummaryMetric> getMyWorkCountSummary();
}
