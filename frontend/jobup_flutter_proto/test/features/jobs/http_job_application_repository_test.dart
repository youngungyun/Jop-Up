import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/http_job_application_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job_application.dart';

const _serverJob = Job(
  id: '1',
  type: '포장',
  day: '오늘',
  district: '광산구',
  title: '상품 포장 보조',
  time: '오전 9:00~오후 1:00 · 4시간',
  pay: '50,000원',
  recruitCount: 2,
  remainingSlots: 1,
  filters: {JobFilter.all, JobFilter.available},
  place: '광주광역시 광산구',
  task: '상품 포장',
  qualifications: [],
);

void main() {
  test('신청 API에 공고와 로그인 회원 ID를 보내고 대기 결과를 파싱한다', () async {
    final client = _ApplicationApiClient(
      response: const ApiResponse(
        statusCode: HttpStatus.created,
        data: {'id': 7, 'status': 'WAITING', 'waitingNumber': 2},
        headers: {},
      ),
    );
    final repository = HttpJobApplicationRepository(
      apiClient: client,
      memberId: 3,
    );

    final result = await repository.apply(_serverJob);

    expect(client.lastPath, '/api/applications');
    expect(client.lastBody, {'jobPostId': 1, 'memberId': 3});
    expect(result, isA<JobApplicationWaitlisted>());
    expect((result as JobApplicationWaitlisted).applicationId, '7');
    expect(result.position, 2);
  });

  test('409 업무 거절은 신청 불가 결과로 반환한다', () async {
    final repository = HttpJobApplicationRepository(
      apiClient: _ApplicationApiClient(
        error: const ApiException(
          statusCode: HttpStatus.conflict,
          message: '신청이 마감된 공고입니다.',
        ),
      ),
      memberId: 3,
    );

    final result = await repository.apply(_serverJob);

    expect(result, isA<JobApplicationUnavailable>());
    expect((result as JobApplicationUnavailable).reason, '신청이 마감된 공고입니다.');
  });

  test('통신 장애는 재시도할 수 있도록 예외를 유지한다', () async {
    final repository = HttpJobApplicationRepository(
      apiClient: _ApplicationApiClient(
        error: const ApiException(message: '서버에 연결할 수 없습니다.'),
      ),
      memberId: 3,
    );

    await expectLater(
      repository.apply(_serverJob),
      throwsA(isA<ApiException>()),
    );
  });

  test('신청 취소 API를 호출한다', () async {
    final client = _ApplicationApiClient(
      response: const ApiResponse(
        statusCode: HttpStatus.ok,
        data: {'id': 7, 'status': 'CANCELED'},
        headers: {},
      ),
    );
    final repository = HttpJobApplicationRepository(
      apiClient: client,
      memberId: 3,
    );

    final result = await repository.cancel('7');

    expect(client.lastPath, '/api/applications/7/cancel');
    expect(result, isA<JobApplicationCancelled>());
  });
}

class _ApplicationApiClient implements ApiClient {
  _ApplicationApiClient({this.response, this.error});

  final ApiResponse? response;
  final ApiException? error;
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastPath = path;
    lastBody = body;
    if (error case final exception?) throw exception;
    return response!;
  }

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) => throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();
}
