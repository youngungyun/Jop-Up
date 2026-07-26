/// 정산 상태. 근로자가 직접 처리하는 동작이 아니라, 서버가 퇴근 인증
/// 완료 시점을 기준으로 자동 계산해서 내려주는 값이다.
enum SettlementStatus {
  paid('지급 완료'),
  pending('정산 예정');

  const SettlementStatus(this.label);

  final String label;

  factory SettlementStatus.fromServerValue(String? value) => switch (value) {
    'PAID' => SettlementStatus.paid,
    _ => SettlementStatus.pending,
  };
}

/// 근무 1건에 대한 정산 내역.
class SettlementRecord {
  const SettlementRecord({
    required this.id,
    required this.jobTitle,
    required this.workDate,
    required this.workHoursLabel,
    required this.amount,
    required this.status,
    this.paidAt,
  });

  final String id;
  final String jobTitle;
  final DateTime workDate;

  /// 서버가 계산해 문구로 내려주는 근무 시간. 예: "3시간".
  final String workHoursLabel;

  /// 원 단위 금액.
  final int amount;

  final SettlementStatus status;

  /// 지급 완료된 경우에만 값이 있다.
  final DateTime? paidAt;

  String get amountLabel => '${_withComma(amount)}원';

  String get workDateLabel =>
      '${workDate.year}년 ${workDate.month}월 ${workDate.day}일';

  factory SettlementRecord.fromJson(Map<String, Object?> json) =>
      SettlementRecord(
        id: '${json['id']}',
        jobTitle: json['jobTitle'] as String? ?? '',
        workDate: DateTime.parse(json['workDate'] as String),
        workHoursLabel: json['workHoursLabel'] as String? ?? '',
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        status: SettlementStatus.fromServerValue(json['status'] as String?),
        paidAt: json['paidAt'] == null
            ? null
            : DateTime.parse(json['paidAt'] as String),
      );
}

/// 정산 화면 전체에 필요한 데이터를 한 번에 담는다.
///
/// [totalPaidAmount]는 프로필 화면의 "잡업 머니" 총액과 같은 값을 가리킨다.
/// 두 화면이 서로 다른 숫자를 보여주지 않도록, 반드시 이 한 곳에서만
/// 값을 가져와 쓴다([settlementSummaryProvider] 참고).
class SettlementSummary {
  const SettlementSummary({
    required this.totalPaidAmount,
    required this.pendingAmount,
    required this.records,
  });

  /// 지금까지 지급 완료된 금액의 누적 합계.
  final int totalPaidAmount;

  /// 아직 지급되지 않고 정산을 기다리는 금액의 합계.
  final int pendingAmount;

  /// 최신순으로 정렬된 근무별 정산 내역.
  final List<SettlementRecord> records;

  String get totalPaidAmountLabel => '${_withComma(totalPaidAmount)}원';

  String get pendingAmountLabel => '${_withComma(pendingAmount)}원';

  factory SettlementSummary.fromJson(Map<String, Object?> json) =>
      SettlementSummary(
        totalPaidAmount: (json['totalPaidAmount'] as num?)?.toInt() ?? 0,
        pendingAmount: (json['pendingAmount'] as num?)?.toInt() ?? 0,
        records: (json['records'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(SettlementRecord.fromJson)
            .toList(growable: false),
      );
}

String _withComma(int value) => value
    .toString()
    .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',');
