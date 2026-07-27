import '../models/settlement.dart';

/// 정산 내역 조회 전용 Repository.
///
/// 근로자가 값을 만들거나 바꾸는 화면이 아니라 서버가 계산해서 내려주는
/// 값을 그대로 보여주는 화면이라, 메서드는 조회 하나뿐이다.
///
/// 백엔드 연동 시 예상 계약:
/// `GET /api/members/me/settlements`
/// ```json
/// {
///   "totalPaidAmount": 486000,
///   "pendingAmount": 39000,
///   "records": [
///     {
///       "id": "1",
///       "jobTitle": "송정동 반찬가게 포장 보조",
///       "workDate": "2026-07-23",
///       "workHoursLabel": "3시간",
///       "amount": 39000,
///       "status": "PAID",
///       "paidAt": "2026-07-23T18:30:00"
///     }
///   ]
/// }
/// ```
abstract interface class SettlementRepository {
  Future<SettlementSummary> getSummary();
}
