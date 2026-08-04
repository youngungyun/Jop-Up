import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/survey/data/http_mutual_survey_repository.dart';
import 'package:jobup_flutter_proto/src/features/survey/models/mutual_survey.dart';

void main() {
  group('HttpMutualSurveyRepository.getPending', () {
    test('평가 대기 목록을 조회하고 역할·마감을 파싱한다', () async {
      final apiClient = _SurveyApiClient(
        getResponse: const ApiResponse(
          statusCode: HttpStatus.ok,
          data: [
            {
              'attendanceRecordId': 7,
              'jobPostId': 101,
              'jobTitle': '편의점 야간',
              'role': 'WORKER',
              'deadline': '2026-08-11T00:00:00Z',
            },
            {
              'attendanceRecordId': 8,
              'jobPostId': 102,
              'jobTitle': '행사 스태프',
              'role': 'EMPLOYER',
              'deadline': null,
            },
          ],
          headers: {},
        ),
      );
      final repository = HttpMutualSurveyRepository(apiClient: apiClient);

      final pending = await repository.getPending();

      expect(apiClient.lastMethod, 'GET');
      expect(apiClient.lastPath, '/api/survey/pending');
      expect(pending, hasLength(2));
      expect(pending[0].attendanceRecordId, 7);
      expect(pending[0].role, SurveyRole.worker);
      expect(pending[0].deadline, isNotNull);
      expect(pending[1].role, SurveyRole.employer);
      expect(pending[1].deadline, isNull);
    });
  });

  group('HttpMutualSurveyRepository.submit', () {
    test('근로자 설문은 /api/survey/worker에 문항과 함께 제출한다', () async {
      final apiClient = _SurveyApiClient();
      final repository = HttpMutualSurveyRepository(apiClient: apiClient);

      await repository.submit(
        role: SurveyRole.worker,
        attendanceRecordId: 7,
        skipped: false,
        answers: const {
          'jobMatchedPosting': true,
          'finishedOnTime': false,
          'wasFriendly': true,
        },
      );

      expect(apiClient.lastMethod, 'POST');
      expect(apiClient.lastPath, '/api/survey/worker');
      expect(apiClient.lastBody, {
        'attendanceRecordId': 7,
        'skipped': false,
        'jobMatchedPosting': true,
        'finishedOnTime': false,
        'wasFriendly': true,
      });
    });

    test('건너뛰기는 문항 없이 skipped=true만 보낸다(서버가 최고점 처리)', () async {
      final apiClient = _SurveyApiClient();
      final repository = HttpMutualSurveyRepository(apiClient: apiClient);

      await repository.submit(
        role: SurveyRole.employer,
        attendanceRecordId: 8,
        skipped: true,
        answers: const {'workedDiligently': false},
      );

      expect(apiClient.lastPath, '/api/survey/employer');
      expect(apiClient.lastBody, {'attendanceRecordId': 8, 'skipped': true});
    });
  });
}

class _SurveyApiClient implements ApiClient {
  _SurveyApiClient({this.getResponse});

  final ApiResponse? getResponse;

  String? lastMethod;
  String? lastPath;
  Object? lastBody;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    return getResponse ??
        (throw StateError('getResponse가 설정되지 않았습니다.'));
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    return const ApiResponse(
      statusCode: HttpStatus.created,
      data: null,
      headers: {},
    );
  }

  @override
  Future<ApiResponse> put(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> patch(String path, {Object? body}) =>
      throw UnimplementedError();

  @override
  Future<ApiResponse> delete(String path, {Object? body}) =>
      throw UnimplementedError();
}
