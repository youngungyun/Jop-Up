import '../models/member_metrics.dart';
import 'member_metrics_repository.dart';

class MockMemberMetricsRepository implements MemberMetricsRepository {
  const MockMemberMetricsRepository();

  @override
  Future<TrustScoreMetric> getMyTrustScore() async =>
      const TrustScoreMetric(92);

  @override
  Future<WalletBalanceMetric> getMyWalletBalance() async =>
      const WalletBalanceMetric(486000);

  @override
  Future<WorkCountSummaryMetric> getMyWorkCountSummary() async =>
      const WorkCountSummaryMetric(workCount: 12, completedWorkCount: 12);
}
