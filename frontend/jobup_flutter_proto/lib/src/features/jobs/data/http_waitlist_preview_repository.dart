import '../../../core/network/api_client.dart';
import '../../../shared/server_time.dart';
import '../models/waitlist_preview.dart';
import 'waitlist_preview_repository.dart';

/// 실제 백엔드(Spring) 대기 목록 API.
///
/// `GET /api/applications/waitlist?memberId=` — WAITING(대기) + OFFERED(수락 가능).
/// `POST /api/applications/{id}/accept` — 승계 제안 수락.
class HttpWaitlistPreviewRepository implements WaitlistPreviewRepository {
  const HttpWaitlistPreviewRepository({
    required this.apiClient,
    required this.memberId,
  });

  final ApiClient apiClient;

  /// 인증(JWT) 연동 전 임시.
  final int memberId;

  @override
  Future<List<WaitlistPreview>> getWaitlistPreviews() async {
    final response = await apiClient.get(
      '/api/applications/waitlist',
      query: {'memberId': memberId},
    );
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(
          (json) => WaitlistPreview(
            id: '${json['applicationId']}',
            jobPostId: json['jobPostId'] == null
                ? null
                : '${json['jobPostId']}',
            jobTitle: json['jobTitle'] as String? ?? '',
            position: (json['position'] as num?)?.toInt() ?? 0,
            recruitCount: (json['recruitCount'] as num?)?.toInt() ?? 1,
            startAt: DateTime.tryParse(json['workStartAt'] as String? ?? ''),
            endAt: DateTime.tryParse(json['workEndAt'] as String? ?? ''),
            pay: (json['pay'] as num?)?.toInt(),
            status: json['status'] == 'OFFERED'
                ? WaitlistPreviewStatus.offerAvailable
                : WaitlistPreviewStatus.waiting,
            offerExpiresAt: parseKoreaLocalDateTime(json['offerExpiresAt']),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<void> acceptOffer(String id) async {
    await apiClient.post('/api/applications/$id/accept');
  }

  @override
  Future<void> rejectOffer(String id) async {
    await apiClient.post('/api/applications/$id/reject');
  }

  @override
  Future<void> cancelWaitlist(String id) async {
    await apiClient.post('/api/applications/$id/cancel');
  }
}
