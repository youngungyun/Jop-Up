import '../models/settlement.dart';
import 'mock_settlements.dart';
import 'settlement_repository.dart';

class MockSettlementRepository implements SettlementRepository {
  const MockSettlementRepository();

  @override
  Future<SettlementSummary> getSummary() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return mockSettlementSummary;
  }
}
