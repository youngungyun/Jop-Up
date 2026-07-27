import '../models/settlement.dart';

/// 백엔드에 정산 도메인이 아직 없어 화면을 채우는 더미 값.
/// 백엔드가 준비되면 이 파일만 지우고 [HttpSettlementRepository]로 교체하면 된다.
///
/// [SettlementSummary.totalPaidAmount]는 프로필 화면에 예전부터 쓰던 값과
/// 그대로 맞춰 뒀다 — 두 화면이 같은 소스를 보게 됐을 뿐, 사용자 눈에 보이는
/// 숫자는 바뀌지 않는다.
// DateTime 생성자는 const가 아니라서(시스템 시간대에 의존) 이 값 전체도
// const로 선언할 수 없다 — final로 충분하다(어차피 한 번만 만들어진다).
final mockSettlementSummary = SettlementSummary(
  totalPaidAmount: 486000,
  pendingAmount: 39000,
  records: [
    SettlementRecord(
      id: 'settlement-pending-1',
      jobTitle: '송정동 반찬가게 포장 보조',
      workDate: DateTime(2026, 7, 23),
      workHoursLabel: '3시간',
      amount: 39000,
      status: SettlementStatus.pending,
    ),
    SettlementRecord(
      id: 'settlement-1',
      jobTitle: '신창동 꽃가게 포장',
      workDate: DateTime(2026, 7, 20),
      workHoursLabel: '3시간',
      amount: 39000,
      status: SettlementStatus.paid,
      paidAt: DateTime(2026, 7, 20, 18, 30),
    ),
    SettlementRecord(
      id: 'settlement-2',
      jobTitle: '월곡동 마트 재고 정리',
      workDate: DateTime(2026, 7, 15),
      workHoursLabel: '4시간',
      amount: 52000,
      status: SettlementStatus.paid,
      paidAt: DateTime(2026, 7, 15, 19, 0),
    ),
    SettlementRecord(
      id: 'settlement-3',
      jobTitle: '하남동 도시락 포장',
      workDate: DateTime(2026, 7, 8),
      workHoursLabel: '3시간',
      amount: 42000,
      status: SettlementStatus.paid,
      paidAt: DateTime(2026, 7, 8, 17, 45),
    ),
  ],
);
