import '../../../core/network/api_client.dart';
import '../models/job_posting.dart';
import 'job_posting_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 구인자 공고 Repository.
///
/// 백엔드가 아직 제공하지 않는 값은 아래처럼 축소해서 채운다.
/// 서버가 해당 기능을 갖추면 이 매핑만 걷어내면 된다.
/// - 급여: 서버는 총액(pay) 하나만 가지고 퇴근 정산도 이 값을 그대로 지급한다.
///   그래서 화면도 총 지급액만 입력받는다(시급 입력은 두지 않는다).
/// - confirmedApplicants: 서버는 확정 인원 수만 준다 → 빈 목록
/// - requiredQualification / minTrustScore: 미구현(F04) → null
class HttpJobPostingRepository implements JobPostingRepository {
  const HttpJobPostingRepository({
    required this.apiClient,
    required this.employerId,
  });

  final ApiClient apiClient;

  /// 인증(F01) 도입 전 임시. 로그인이 붙으면 서버가 토큰에서 주체를 꺼내므로
  /// 이 필드와 아래 쿼리 파라미터는 함께 사라진다.
  final int employerId;

  static const _basePath = '/api/job-posts';

  @override
  Future<List<JobPosting>> getMyJobPostings() async {
    final response = await apiClient.get(
      '$_basePath/my',
      query: {'employerId': employerId},
    );
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, Object?>>()
        .map(_toJobPosting)
        .toList(growable: false);
  }

  @override
  Future<JobPosting> createJobPosting(JobPostingDraft draft) async {
    final response = await apiClient.post(
      _basePath,
      body: _toCreateBody(draft),
    );
    // 서버는 201 + Location 헤더만 준다(본문 없음). 위치에서 id를 얻어 다시 조회한다.
    final id = _idFromLocation(response.headers['location']);
    if (id == null) {
      throw const ApiException(message: '생성된 공고를 확인하지 못했습니다.');
    }
    return _getById(id);
  }

  @override
  Future<JobPosting> updateJobPosting(String id, JobPostingDraft draft) async {
    await apiClient.put('$_basePath/$id', body: _toUpdateBody(draft));
    return _getById(id);
  }

  @override
  Future<JobPosting> closeJobPosting(String id) {
    // 조기 마감은 없앴다. 공고 등록 시 정한 모집 마감기한에 서버가 자동으로 마감한다.
    // 화면에서 마감 버튼이 제거되면 이 메서드도 인터페이스에서 함께 걷어낸다.
    throw const ApiException(message: '공고는 설정한 모집 마감기한에 자동으로 마감돼요.');
  }

  @override
  Future<JobPosting> cancelJobPosting(String id) async {
    await apiClient.post('$_basePath/$id/cancel');
    // 취소는 204(본문 없음)이므로 갱신된 상태를 다시 읽어온다.
    return _getById(id);
  }

  @override
  Future<List<ConfirmedApplicant>> getConfirmedApplicants(
    String jobPostingId,
  ) async {
    final response = await apiClient.get(
      '/api/applications/confirmed',
      query: {'jobPostId': jobPostingId},
    );
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, Object?>>()
        .map(
          (json) => ConfirmedApplicant(
            id: '${json['memberId']}',
            name: json['name'] as String? ?? '',
            confirmedAt: DateTime.parse(json['confirmedAt'] as String),
          ),
        )
        .toList(growable: false);
  }

  Future<JobPosting> _getById(String id) async {
    final response = await apiClient.get('$_basePath/$id');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const ApiException(message: '공고 정보를 읽지 못했습니다.');
    }
    return _toJobPosting(data);
  }

  Map<String, Object?> _toCreateBody(JobPostingDraft draft) {
    // GET /api/addresses에서 선택한 주소와 행정구역 코드를 그대로 담는다.
    // 임의 기본 지역으로 대체하면 다른 지역 공고가 광산구 공고로 노출되므로,
    // 화면 검증을 우회한 호출도 여기서 한 번 더 차단한다.
    final bcode = _requiredAddressValue(draft.bcode);
    final sigunguCode = _requiredAddressValue(draft.sigunguCode);
    final sido = _requiredAddressValue(draft.sido);
    final sigungu = _requiredAddressValue(draft.sigungu);
    return {
      'employerId': employerId,
      'title': draft.title,
      'description': draft.description,
      'workStartAt': _toServerDateTime(draft.workStartAt),
      'workEndAt': _toServerDateTime(draft.workEndAt),
      'pay': draft.payAmount,
      'addressBase': draft.location,
      'addressDetail': null,
      'bcode': bcode,
      'sigunguCode': sigunguCode,
      'sido': sido,
      'sigungu': sigungu,
      'recruitCount': draft.capacity,
      'applicationDeadline': _toServerDateTime(draft.applicationDeadline),
      // 필수 자격증·신뢰 점수 하한을 서버에 저장한다(선택 입력). 서버는 null이면 제한 없음.
      'requiredCertificationIds': draft.requiredCertificationIds,
      'minTrustScore': draft.minTrustScore,
    };
  }

  Map<String, Object?> _toUpdateBody(JobPostingDraft draft) {
    final body = _toCreateBody(draft);
    body.remove('employerId');
    return body;
  }

  JobPosting _toJobPosting(Map<String, Object?> json) {
    return JobPosting(
      id: '${json['id']}',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      workStartAt: DateTime.parse(json['workStartAt'] as String),
      workEndAt: DateTime.parse(json['workEndAt'] as String),
      location: _joinAddress(json),
      payAmount: (json['pay'] as num?)?.toInt() ?? 0,
      capacity: (json['recruitCount'] as num?)?.toInt() ?? 0,
      status: _toStatus(json['status'] as String?),
      applicationDeadline: json['applicationDeadline'] == null
          ? null
          : DateTime.parse(json['applicationDeadline'] as String),
      addressBase: json['addressBase'] as String?,
      addressDetail: json['addressDetail'] as String?,
      bcode: json['bcode'] as String?,
      sigunguCode: json['sigunguCode'] as String?,
      sido: json['sido'] as String?,
      sigungu: json['sigungu'] as String?,
      // 필수 자격증(이름 표시·수정 화면 복원용)과 신뢰 점수 하한.
      requiredCertifications:
          (json['requiredCertifications'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(
                (item) => RequiredCertification(
                  id: (item['id'] as num?)?.toInt() ?? 0,
                  name: item['name'] as String? ?? '',
                ),
              )
              .where((item) => item.id != 0)
              .toList(growable: false),
      minTrustScore: (json['minTrustScore'] as num?)?.toInt(),
      confirmedApplicants: const [],
      // 명단은 별도 API(getConfirmedApplicants)로 불러온다. 확정 수만 서버 값으로 표시한다.
      confirmedCount: (json['filledCount'] as num?)?.toInt(),
    );
  }

  String _joinAddress(Map<String, Object?> json) {
    final base = json['addressBase'] as String? ?? '';
    final detail = json['addressDetail'] as String?;
    if (detail == null || detail.isEmpty) return base;
    return '$base $detail';
  }

  JobPostingStatus _toStatus(String? raw) {
    return switch (raw) {
      'OPEN' => JobPostingStatus.recruiting,
      'CANCELED' => JobPostingStatus.canceled,
      // CLOSED와 COMPLETED 모두 "더 이상 지원을 받지 않는" 상태라 마감으로 묶는다.
      _ => JobPostingStatus.closed,
    };
  }

  /// 서버의 LocalDateTime은 타임존 없는 ISO 문자열이다. 초 단위까지만 보낸다.
  String _toServerDateTime(DateTime value) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)}'
        'T${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  String? _idFromLocation(String? location) {
    if (location == null || location.isEmpty) return null;
    final segments = location.split('/').where((s) => s.isNotEmpty).toList();
    return segments.isEmpty ? null : segments.last;
  }

  String _requiredAddressValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      throw const ApiException(message: '검색 결과에서 근무 장소를 선택해 주세요.');
    }
    return value;
  }
}
