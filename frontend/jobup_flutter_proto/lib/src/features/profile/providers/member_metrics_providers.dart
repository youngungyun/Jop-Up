import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_member_metrics_repository.dart';
import '../data/member_metrics_repository.dart';
import '../data/mock_member_metrics_repository.dart';
import '../models/member_metrics.dart';

final memberMetricsRepositoryProvider = Provider<MemberMetricsRepository>((
  ref,
) {
  if (ref.watch(appConfigProvider).useMockAuth) {
    return const MockMemberMetricsRepository();
  }
  return HttpMemberMetricsRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'memberMetricsRepositoryProvider');

final trustScoreProvider = FutureProvider.autoDispose<TrustScoreMetric>(
  (ref) => ref.watch(memberMetricsRepositoryProvider).getMyTrustScore(),
  name: 'trustScoreProvider',
);

final walletBalanceProvider = FutureProvider.autoDispose<WalletBalanceMetric>(
  (ref) => ref.watch(memberMetricsRepositoryProvider).getMyWalletBalance(),
  name: 'walletBalanceProvider',
);

final workCountSummaryProvider =
    FutureProvider.autoDispose<WorkCountSummaryMetric>(
      (ref) =>
          ref.watch(memberMetricsRepositoryProvider).getMyWorkCountSummary(),
      name: 'workCountSummaryProvider',
    );
