import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/http_job_repository.dart';

void main() {
  test('현재 백엔드 공고 응답에서 선택 필드가 없어도 목록을 파싱한다', () async {
    final repository = HttpJobRepository(
      apiClient: _JobPostApiClient(),
      memberId: 1,
    );

    final jobs = await repository.getJobs();

    expect(jobs, hasLength(1));
    expect(jobs.single.id, '2');
    expect(jobs.single.title, '물류센터 포장 알바 구합니다');
    expect(jobs.single.district, '광산구');
    expect(jobs.single.remainingSlots, 3);
  });

  test('시연 모드에서는 시군구 공고 조회 API를 사용한다', () async {
    final repository = HttpJobRepository(
      apiClient: _JobPostApiClient(
        expectedPath: '/api/job-posts',
        expectedQuery: const {'sigunguCode': '29200'},
      ),
      memberId: 1,
      demoSigunguCode: '29200',
    );

    final jobs = await repository.getJobs();

    expect(jobs, hasLength(1));
    expect(jobs.single.district, '광산구');
  });
}

class _JobPostApiClient implements ApiClient {
  const _JobPostApiClient({
    this.expectedPath = '/api/job-posts/feed',
    this.expectedQuery = const {'memberId': 1},
  });

  final String expectedPath;
  final Map<String, Object?> expectedQuery;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    expect(path, expectedPath);
    expect(query, expectedQuery);
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: [
        {
          'id': 2,
          'employerId': 1,
          'title': '물류센터 포장 알바 구합니다',
          'description': '박스 포장 및 정리 보조 업무입니다.',
          'workStartAt': '2026-08-01T09:00:00',
          'workEndAt': '2026-08-01T13:00:00',
          'pay': 50000,
          'addressBase': '광주광역시 광산구 하남산단6번로 20',
          'addressDetail': '1층',
          'sido': '광주광역시',
          'sigungu': '광산구',
          'sigunguCode': '29200',
          'recruitCount': 3,
          'filledCount': 0,
          'remainingCount': 3,
          'applicationDeadline': '2026-07-31T23:00:00',
          'status': 'OPEN',
          'createdAt': '2026-07-25T23:26:25',
        },
      ],
      headers: {},
    );
  }

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> post(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
