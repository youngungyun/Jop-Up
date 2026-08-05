import '../models/employer_review_summary.dart';

abstract interface class EmployerReviewRepository {
  /// 구인자가 근로자들에게 받은 평가 집계. 평가가 없으면 건수 0으로 온다.
  Future<EmployerReviewSummary> getSummary(int employerId);
}
