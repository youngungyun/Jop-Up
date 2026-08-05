import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../auth/auth_session.dart';
import '../../profile/models/work_preference_option.dart';
import '../../profile/providers/work_preference_providers.dart';
import '../data/http_job_repository.dart';
import '../data/job_repository.dart';
import '../models/job.dart';
import '../models/job_search_filters.dart';
import '../models/job_time_bucket.dart';

final jobRepositoryProvider = Provider<JobRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  final memberId = ref.watch(
    authSessionProvider.select((session) => session.memberId),
  );
  if (memberId == null) {
    throw StateError('로그인한 회원 정보를 확인할 수 없습니다.');
  }
  return HttpJobRepository(
    apiClient: ref.watch(apiClientProvider),
    memberId: memberId,
    demoSigunguCode: config.demoJobSigunguCode,
  );
}, name: 'jobRepositoryProvider');

/// 홈 상단 필터바에 나열하는 근무 조건 키워드 카탈로그(예: 실내 근무, 냉난방 완비).
///
/// 프로필의 근무 조건 선택과 같은 서버 카탈로그(`/api/work-condition`)를 읽는다.
/// 사용자별 값이 아니라 전역 목록이라 여기서 한 번 받아 두고 홈에서 칩으로 편다.
final jobConditionCatalogProvider = FutureProvider<List<WorkPreferenceOption>>((
  ref,
) {
  final repository = ref.watch(workPreferenceRepositoryProvider);
  return repository.getWorkConditionCatalog();
}, name: 'jobConditionCatalogProvider');

/// 홈에서 켠 근무 조건 필터의 ID들. 비어 있으면 '전체'.
///
/// 켠 조건은 서버 검색(`workConditionIds`)으로 넘어가고, 서버가 그 조건을
/// 모두(AND) 갖춘 공고만 돌려준다. '전체'는 조건이 아니라 "고른 것 없음"이라
/// 이 집합을 비우는 것으로 표현한다.
final selectedJobConditionIdsProvider =
    NotifierProvider<SelectedJobConditionIdsController, Set<int>>(
      SelectedJobConditionIdsController.new,
      name: 'selectedJobConditionIdsProvider',
    );

class SelectedJobConditionIdsController extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void toggle(int workConditionId) {
    final next = {...state};
    if (!next.remove(workConditionId)) next.add(workConditionId);
    state = next;
  }

  /// 필터 시트에서 고른 결과를 한 번에 반영한다(칩마다 재조회하지 않으려고).
  void setAll(Set<int> ids) {
    state = {...ids};
  }

  void clear() {
    state = const {};
  }
}

/// 홈에서 켠 자격증 필터의 ID들. 근무 조건과 같은 방식으로 서버 검색
/// (`certificationIds`)으로 넘어가고, 서버가 그 자격증을 요구하는 공고를 거른다.
final selectedJobCertificationIdsProvider =
    NotifierProvider<SelectedJobCertificationIdsController, Set<int>>(
      SelectedJobCertificationIdsController.new,
      name: 'selectedJobCertificationIdsProvider',
    );

class SelectedJobCertificationIdsController extends Notifier<Set<int>> {
  @override
  Set<int> build() => const {};

  void toggle(int certificationId) {
    final next = {...state};
    if (!next.remove(certificationId)) next.add(certificationId);
    state = next;
  }

  void setAll(Set<int> ids) {
    state = {...ids};
  }

  void clear() {
    state = const {};
  }
}

/// 홈에서 고른 근무 시간대들. 여러 개를 켤 수 있다. 피드가 시각 범위를 하나만
/// 받아 서버로는 못 넘기므로, 지역처럼 앱에서 공고의 시작 시각으로 거른다
/// (고른 시간대 중 하나라도 맞으면 노출 — OR).
final selectedJobTimeBucketsProvider =
    NotifierProvider<SelectedJobTimeBucketsController, Set<JobTimeBucket>>(
      SelectedJobTimeBucketsController.new,
      name: 'selectedJobTimeBucketsProvider',
    );

class SelectedJobTimeBucketsController extends Notifier<Set<JobTimeBucket>> {
  @override
  Set<JobTimeBucket> build() => const {};

  void toggle(JobTimeBucket bucket) {
    final next = {...state};
    if (!next.remove(bucket)) next.add(bucket);
    state = next;
  }

  void setAll(Set<JobTimeBucket> buckets) {
    state = {...buckets};
  }

  void clear() {
    state = const {};
  }
}

/// 홈에서 고른 근무 날짜들. 여러 날을 켤 수 있다. 그 날짜 중 하루에 일하는
/// 공고를 보여준다. 피드가 날짜 범위를 하나만 받아 서버로는 못 넘기므로 앱에서
/// 공고 시작일로 거른다(OR).
final selectedJobDatesProvider =
    NotifierProvider<SelectedJobDatesController, Set<DateTime>>(
      SelectedJobDatesController.new,
      name: 'selectedJobDatesProvider',
    );

class SelectedJobDatesController extends Notifier<Set<DateTime>> {
  @override
  Set<DateTime> build() => const {};

  /// 시각은 버리고 '그 날'로 맞춘다. 같은 날을 다시 고르면 뺀다.
  void toggle(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final next = {...state};
    if (!next.remove(day)) next.add(day);
    state = next;
  }

  void setAll(Set<DateTime> dates) {
    state = {for (final d in dates) DateTime(d.year, d.month, d.day)};
  }

  void clear() {
    state = const {};
  }
}

final jobListProvider = AsyncNotifierProvider<JobListController, List<Job>>(
  JobListController.new,
  name: 'jobListProvider',
);

/// AI 대화로 모은 검색 조건. AI 결과 화면에서만 쓴다.
final jobSearchFiltersProvider =
    NotifierProvider<JobSearchFiltersController, JobSearchFilters>(
      JobSearchFiltersController.new,
      name: 'jobSearchFiltersProvider',
    );

/// AI가 모은 조건으로만 조회한 공고 목록.
///
/// 홈의 [jobListProvider]와 완전히 분리돼 있어서, AI 검색을 해도 홈 목록은
/// 그대로 남는다.
final aiJobListProvider =
    AsyncNotifierProvider<AiJobListController, List<Job>>(
      AiJobListController.new,
      name: 'aiJobListProvider',
    );

class AiJobListController extends AsyncNotifier<List<Job>> {
  @override
  Future<List<Job>> build() {
    final search = ref.watch(jobSearchFiltersProvider);
    final repository = ref.watch(jobRepositoryProvider);
    return repository.getJobs(search: search);
  }

  void retry() {
    ref.invalidateSelf();
  }

  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }
}

class JobSearchFiltersController extends Notifier<JobSearchFilters> {
  @override
  JobSearchFilters build() => JobSearchFilters.none;

  void apply(JobSearchFilters filters) {
    state = filters;
  }

  void clear() {
    state = JobSearchFilters.none;
  }
}

/// 홈에서 고른 지역(시군구). 코드→이름. 피드가 지역 파라미터를 받지 않으므로
/// 서버가 아니라 앱에서 결과를 좁힌다(관심 지역 피드 안에서 고른다).
final selectedJobDistrictsProvider =
    NotifierProvider<SelectedJobDistrictsController, Map<String, String>>(
      SelectedJobDistrictsController.new,
      name: 'selectedJobDistrictsProvider',
    );

class SelectedJobDistrictsController extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() => const {};

  void add(String sigunguCode, String label) {
    state = {...state, sigunguCode: label};
  }

  void remove(String sigunguCode) {
    state = {...state}..remove(sigunguCode);
  }

  void setAll(Map<String, String> districts) {
    state = {...districts};
  }

  void clear() {
    state = const {};
  }
}

/// 지역 필터의 후보. 지금 피드에 있는 공고들의 서로 다른 시군구만 모은다.
/// 전국 목록 대신 실제 공고가 있는 지역만 검색·선택하게 한다.
final jobDistrictOptionsProvider =
    Provider<List<({String code, String label})>>((ref) {
      final jobs = ref.watch(jobListProvider).value ?? const <Job>[];
      final byCode = <String, String>{};
      for (final job in jobs) {
        if (job.sigunguCode.isNotEmpty) byCode[job.sigunguCode] = job.district;
      }
      final options = byCode.entries
          .map((entry) => (code: entry.key, label: entry.value))
          .toList();
      options.sort((a, b) => a.label.compareTo(b.label));
      return options;
    }, name: 'jobDistrictOptionsProvider');

/// 화면에 실제로 보여줄 공고 목록. 서버가 준 [jobListProvider] 결과에 피드가
/// 표현 못 하는 필터(지역·근무 시간대·날짜)를 앱에서 얹는다. 각 필터는 고른 것
/// 중 하나라도 맞으면 통과(OR)하고, 서로 다른 필터끼리는 모두 만족해야 한다.
final visibleJobListProvider = Provider<AsyncValue<List<Job>>>((ref) {
  final jobs = ref.watch(jobListProvider);
  final districts = ref.watch(selectedJobDistrictsProvider);
  final timeBuckets = ref.watch(selectedJobTimeBucketsProvider);
  final dates = ref.watch(selectedJobDatesProvider);
  if (districts.isEmpty && timeBuckets.isEmpty && dates.isEmpty) return jobs;
  return jobs.whenData(
    (list) => list.where((job) {
      if (districts.isNotEmpty && !districts.containsKey(job.sigunguCode)) {
        return false;
      }
      final start = job.workStartAt;
      // 시작 일시를 모르는 공고(목업 등)는 시간대·날짜로 걸러내지 않는다.
      if (start != null) {
        if (timeBuckets.isNotEmpty &&
            !timeBuckets.any((bucket) => bucket.matchesStart(start))) {
          return false;
        }
        if (dates.isNotEmpty &&
            !dates.contains(DateTime(start.year, start.month, start.day))) {
          return false;
        }
      }
      return true;
    }).toList(growable: false),
  );
}, name: 'visibleJobListProvider');

class JobListController extends AsyncNotifier<List<Job>> {
  @override
  Future<List<Job>> build() {
    final conditionIds = ref.watch(selectedJobConditionIdsProvider);
    final certificationIds = ref.watch(selectedJobCertificationIdsProvider);
    final repository = ref.watch(jobRepositoryProvider);
    // 근무 조건·자격증만 서버 검색으로 넘긴다. 시간대·날짜·지역은 여러 개를
    // 고를 수 있는데 피드가 그걸 표현하지 못해, 앱에서 거른다
    // ([visibleJobListProvider]).
    // 홈 목록은 AI 조건을 타지 않는다. AI 결과는 전용 화면에서만 보여준다.
    final hasFilters =
        conditionIds.isNotEmpty || certificationIds.isNotEmpty;
    final search = hasFilters
        ? JobSearchFilters(
            workConditionIds: conditionIds.toList(),
            certificationIds: certificationIds.toList(),
          )
        : JobSearchFilters.none;
    return repository.getJobs(search: search);
  }

  void retry() {
    ref.invalidateSelf();
  }

  /// 당겨서 새로고침용. RefreshIndicator가 스피너를 언제 감출지 알아야 하므로
  /// 재조회가 끝날 때까지 기다리는 Future를 돌려준다.
  Future<void> refresh() {
    ref.invalidateSelf();
    return future;
  }
}
