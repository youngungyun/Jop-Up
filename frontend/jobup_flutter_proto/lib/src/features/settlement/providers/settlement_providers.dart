import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_settlement_repository.dart';
import '../data/mock_settlement_repository.dart';
import '../data/settlement_repository.dart';
import '../models/settlement.dart';

final settlementRepositoryProvider = Provider<SettlementRepository>((ref) {
  if (ref.watch(appConfigProvider).useMockAuth) {
    return const MockSettlementRepository();
  }
  return HttpSettlementRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'settlementRepositoryProvider');

final settlementSummaryProvider =
    AsyncNotifierProvider<SettlementSummaryController, SettlementSummary>(
      SettlementSummaryController.new,
      name: 'settlementSummaryProvider',
    );

class SettlementSummaryController extends AsyncNotifier<SettlementSummary> {
  @override
  Future<SettlementSummary> build() {
    final repository = ref.watch(settlementRepositoryProvider);
    return repository.getSummary();
  }

  void retry() {
    ref.invalidateSelf();
  }

  /// 당겨서 새로고침용. RefreshIndicator가 스피너를 언제 감출지 알아야 하므로
  /// 재조회가 끝날 때까지 기다리는 Future를 돌려준다.
  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }
}
