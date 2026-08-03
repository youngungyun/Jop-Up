import '../models/settlement.dart';

/// 정산 내역 조회 전용 Repository.
///
/// 근로자가 값을 만들거나 바꾸는 화면이 아니라 서버가 계산해서 내려주는
/// 값을 그대로 보여주는 화면이라, 메서드는 조회 하나뿐이다.
///
/// 백엔드 `GET /api/settlement/me`의 최근 정산 목록을 화면용 요약으로 변환한다.
abstract interface class SettlementRepository {
  Future<SettlementSummary> getSummary();
}
