import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_settlement_repository.dart';
import '../data/settlement_repository.dart';
import '../models/settlement.dart';

// 백엔드 API 준비되면 이 줄만 HttpSettlementRepository로 교체하면 된다.
final settlementRepositoryProvider = Provider<SettlementRepository>(
  (ref) => const MockSettlementRepository(),
  name: 'settlementRepositoryProvider',
);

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
