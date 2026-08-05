import '../../../core/network/api_client.dart';
import '../models/employer_review_summary.dart';
import 'employer_review_repository.dart';

class HttpEmployerReviewRepository implements EmployerReviewRepository {
  const HttpEmployerReviewRepository({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<EmployerReviewSummary> getSummary(int employerId) async {
    final response = await apiClient.get(
      '/api/survey/employer/$employerId/summary',
    );
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const ApiException(message: '구인자 평가를 확인하지 못했습니다.');
    }
    return EmployerReviewSummary.fromJson(data);
  }
}
