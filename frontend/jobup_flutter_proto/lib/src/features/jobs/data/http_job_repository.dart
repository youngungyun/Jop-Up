import '../../../core/network/api_client.dart';
import '../models/job.dart';
import '../models/job_search_filters.dart';
import 'job_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 구직자 공고 Repository.
///
/// 서버는 값(금액·일시)만 주고 표시 문구는 주지 않으므로 여기서 가공한다.
/// 백엔드에 없는 값 처리:
/// - type: 업종 필드가 아직 없다 → '단기'
/// - JobFilter.available: 자격 조건(F04·F10)이 미구현이라 모두 신청 가능으로 본다
class HttpJobRepository implements JobRepository {
  const HttpJobRepository({
    required this.apiClient,
    required this.memberId,
    this.demoSigunguCode = '',
  });

  final ApiClient apiClient;
  final int memberId;
  final String demoSigunguCode;

  @override
  Future<Job> getJob(String id) async {
    final response = await apiClient.get('/api/job-posts/$id');
    final data = response.data;
    if (data is! Map<String, Object?>) {
      throw const ApiException(message: '공고 상세 정보를 확인하지 못했습니다.');
    }
    return _toJob(data);
  }

  @override
  Future<List<Job>> getJobs({
    Set<JobFilter> filters = const {},
    JobSearchFilters search = JobSearchFilters.none,
  }) async {
    // 데모 피드는 회원 관심지역이 아니라 고정 지역을 보는 경로라 검색 조건을
    // 받지 않는다.
    final useDemoFeed = demoSigunguCode.isNotEmpty;
    final response = await apiClient.get(
      useDemoFeed ? '/api/job-posts' : '/api/job-posts/feed',
      query: useDemoFeed
          ? {'sigunguCode': demoSigunguCode}
          : {'memberId': memberId, ...search.toQuery()},
    );
    final data = response.data;
    if (data is! List) return const [];

    final jobs = data
        .whereType<Map<String, Object?>>()
        .map(_toJob)
        .toList(growable: false);

    // 고른 조건을 모두 만족하는 공고만 남긴다(AND). 아무것도 안 골랐으면 전체.
    if (filters.isEmpty) return jobs;
    return jobs
        .where((job) => filters.every((filter) => job.filters.contains(filter)))
        .toList();
  }

  Job _toJob(Map<String, Object?> json) {
    final start = DateTime.parse(json['workStartAt'] as String);
    final end = DateTime.parse(json['workEndAt'] as String);
    final remaining = (json['remainingCount'] as num?)?.toInt() ?? 0;

    return Job(
      id: '${json['id']}',
      type: '단기',
      day: _dayLabel(start),
      district: json['sigungu'] as String? ?? '',
      sigunguCode: json['sigunguCode'] as String? ?? '',
      title: json['title'] as String? ?? '',
      time: _timeRangeLabel(start, end),
      pay: '${_withComma((json['pay'] as num?)?.toInt() ?? 0)}원',
      recruitCount: (json['recruitCount'] as num?)?.toInt() ?? remaining,
      remainingSlots: remaining,
      filters: _filtersOf(start),
      place: json['addressBase'] as String? ?? '',
      task: json['description'] as String? ?? '',
      qualifications: (json['qualifications'] as List<Object?>? ?? const [])
          .map((item) => item.toString())
          .toList(growable: false),
      // 신청 자격 판정용 요구 조건. 서버 `JobPostResponse`가 requiredCertifications
      // (id·name)를 내려준다. minTrustScore는 백엔드에 아직 컬럼이 없어 보통
      // 빠져 있으므로, 없으면 제한 없음(null)으로 둔다.
      requiredCertifications:
          (json['requiredCertifications'] as List<Object?>? ?? const [])
              .whereType<Map<String, Object?>>()
              .map(
                (certification) => JobCertification(
                  id: (certification['id'] as num?)?.toInt() ?? 0,
                  name: certification['name'] as String? ?? '',
                ),
              )
              .where((certification) => certification.id != 0)
              .toList(growable: false),
      minTrustScore: (json['minTrustScore'] as num?)?.toInt(),
      employerDisplayName: json['employerDisplayName'] as String? ?? '',
      employerVerified: json['employerVerified'] as bool? ?? false,
      employerId: (json['employerId'] as num?)?.toInt(),
      workStartAt: start,
    );
  }

  Set<JobFilter> _filtersOf(DateTime start) {
    final filters = <JobFilter>{JobFilter.all, JobFilter.available};
    if (_isToday(start)) filters.add(JobFilter.today);
    if (start.hour < 12) filters.add(JobFilter.morning);
    return filters;
  }

  bool _isToday(DateTime value) {
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }

  String _dayLabel(DateTime start) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(start.year, start.month, start.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return '오늘';
    if (diff == 1) return '내일';
    return '${start.month}월 ${start.day}일';
  }

  String _timeRangeLabel(DateTime start, DateTime end) {
    final hours = end.difference(start).inMinutes / 60;
    final hourLabel = hours == hours.roundToDouble()
        ? '${hours.round()}시간'
        : '${hours.toStringAsFixed(1)}시간';
    return '${_clock(start)}~${_clock(end)} · $hourLabel';
  }

  String _clock(DateTime value) {
    final period = value.hour < 12 ? '오전' : '오후';
    final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    return '$period $hour12:$minute';
  }

  String _withComma(int value) => value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
}
