import 'dart:io';

import '../../../core/network/api_client.dart';
import '../models/job.dart';
import '../models/job_application.dart';
import 'job_application_repository.dart';

/// 실제 백엔드(Spring) 신청 API.
///
/// `POST /api/applications` — 자리 있으면 즉시 확정, 없으면 대기열 등록(멱등).
/// `POST /api/applications/{id}/cancel` — 취소(확정 자리는 승계 릴레이로).
class HttpJobApplicationRepository implements JobApplicationRepository {
  const HttpJobApplicationRepository({
    required this.apiClient,
    required this.memberId,
  });

  final ApiClient apiClient;

  /// 인증(JWT) 연동 전 임시.
  final int memberId;

  static const _basePath = '/api/applications';

  @override
  Future<JobApplicationOutcome> apply(Job job) async {
    try {
      final response = await apiClient.post(
        _basePath,
        body: {'jobPostId': int.parse(job.id), 'memberId': memberId},
      );
      final data = response.data;
      if (data is! Map<String, Object?>) {
        return const JobApplicationUnavailable(reason: '신청 결과를 확인하지 못했어요.');
      }
      final applicationId = '${data['id']}';
      final waitingNumber = (data['waitingNumber'] as num?)?.toInt();
      if (data['status'] == 'WAITING' && waitingNumber != null) {
        return JobApplicationWaitlisted(
          applicationId: applicationId,
          position: waitingNumber,
        );
      }
      return JobApplicationConfirmed(applicationId: applicationId);
    } on ApiException catch (error) {
      // 사라진 공고(404), 마감·취소된 공고(409)는 사용자가 다른 공고를
      // 선택해야 하는 업무 결과다. 통신 장애·5xx는 재시도할 수 있도록 상위로 올린다.
      if (error.statusCode == HttpStatus.notFound ||
          error.statusCode == HttpStatus.conflict) {
        return JobApplicationUnavailable(reason: error.message);
      }
      rethrow;
    }
  }

  @override
  Future<JobApplicationCancelled> cancel(String applicationId) async {
    await apiClient.post('$_basePath/$applicationId/cancel');
    return const JobApplicationCancelled();
  }
}
