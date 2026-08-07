import '../../../core/network/api_client.dart';
import '../models/settlement.dart';
import 'settlement_repository.dart';

class HttpSettlementRepository implements SettlementRepository {
  const HttpSettlementRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<SettlementSummary> getSummary() async {
    final response = await apiClient.get('/api/settlement/me');
    final data = response.data;
    if (data is! List<Object?>) {
      throw const FormatException('정산 내역 응답 형식이 올바르지 않습니다.');
    }

    final records = <SettlementRecord>[];
    for (var index = 0; index < data.length; index++) {
      final json = data[index];
      if (json is! Map<String, Object?>) continue;
      final workDate = DateTime.parse(json['workDate'] as String);
      records.add(
        SettlementRecord(
          id: '${workDate.toIso8601String()}-$index',
          jobTitle: json['jobTitle'] as String? ?? '',
          workDate: workDate,
          workHoursLabel: '시간 정보 없음',
          amount: (json['amount'] as num?)?.toInt() ?? 0,
          status: SettlementStatus.paid,
        ),
      );
    }

    return SettlementSummary(
      totalPaidAmount: records.fold(0, (sum, record) => sum + record.amount),
      pendingAmount: 0,
      records: List.unmodifiable(records),
    );
  }
}
