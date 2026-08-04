import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/attendance/data/http_attendance_repository.dart';
import 'package:jobup_flutter_proto/src/features/attendance/models/attendance.dart';

void main() {
  group('HttpAttendanceRepository.issueQrToken', () {
    test('공고 코드 발급 경로와 type 쿼리로 요청하고 code를 반환한다', () async {
      final apiClient = _AttendanceApiClient(
        getResponse: const ApiResponse(
          statusCode: HttpStatus.ok,
          data: {'code': 'CODE-XYZ'},
          headers: {},
        ),
      );
      final repository = HttpAttendanceRepository(apiClient: apiClient);

      final token = await repository.issueQrToken(
        scheduleId: '42',
        stage: AttendanceStage.checkOut,
      );

      expect(apiClient.lastMethod, 'GET');
      expect(apiClient.lastPath, '/api/job-posts/42/code');
      expect(apiClient.lastQuery, {'type': 'CHECK_OUT'});
      expect(token, 'CODE-XYZ');
    });

    test('응답에 code가 없으면 ApiException을 던진다', () async {
      final apiClient = _AttendanceApiClient(
        getResponse: const ApiResponse(
          statusCode: HttpStatus.ok,
          data: {'unexpected': true},
          headers: {},
        ),
      );
      final repository = HttpAttendanceRepository(apiClient: apiClient);

      expect(
        () => repository.issueQrToken(
          scheduleId: '1',
          stage: AttendanceStage.checkIn,
        ),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('HttpAttendanceRepository.submitScan', () {
    Future<AttendanceScanOutcome> scanWith(_AttendanceApiClient apiClient) {
      return HttpAttendanceRepository(apiClient: apiClient).submitScan(
        scheduleId: 'schedule-1',
        stage: AttendanceStage.checkIn,
        scannedValue: 'SCANNED-CODE',
      );
    }

    test('200이면 code만 본문에 담아 요청하고 성공을 반환한다', () async {
      final apiClient = _AttendanceApiClient(
        postResponse: const ApiResponse(
          statusCode: HttpStatus.ok,
          data: {
            'type': 'CHECK_IN',
            'status': 'IN_PROGRESS',
            'processedAt': '2026-08-04T00:00:00Z',
          },
          headers: {},
        ),
      );

      final outcome = await scanWith(apiClient);

      expect(apiClient.lastMethod, 'POST');
      expect(apiClient.lastPath, '/api/attendance');
      expect(apiClient.lastBody, {'code': 'SCANNED-CODE'});
      expect(outcome, AttendanceScanOutcome.success);
    });

    test('상태 코드별로 결과 분기를 매핑한다', () async {
      Future<AttendanceScanOutcome> scanFailing(int statusCode) {
        return scanWith(
          _AttendanceApiClient(
            postError: ApiException(statusCode: statusCode, message: 'fail'),
          ),
        );
      }

      expect(await scanFailing(400), AttendanceScanOutcome.invalidFormat);
      expect(await scanFailing(404), AttendanceScanOutcome.wrongPosting);
      expect(await scanFailing(409), AttendanceScanOutcome.duplicate);
      expect(await scanFailing(500), AttendanceScanOutcome.serverError);
    });

    test('상태 코드 없는(네트워크) 오류는 serverError로 처리한다', () async {
      final outcome = await scanWith(
        _AttendanceApiClient(
          postError: const ApiException(message: '서버에 연결할 수 없습니다.'),
        ),
      );

      expect(outcome, AttendanceScanOutcome.serverError);
    });
  });
}

class _AttendanceApiClient implements ApiClient {
  _AttendanceApiClient({
    this.getResponse,
    this.postResponse,
    this.postError,
  });

  final ApiResponse? getResponse;
  final ApiResponse? postResponse;
  final ApiException? postError;

  String? lastMethod;
  String? lastPath;
  Map<String, Object?>? lastQuery;
  Object? lastBody;

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    lastMethod = 'GET';
    lastPath = path;
    lastQuery = query;
    return getResponse ??
        (throw StateError('getResponse가 설정되지 않았습니다.'));
  }

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    if (postError != null) throw postError!;
    return postResponse ??
        (throw StateError('postResponse가 설정되지 않았습니다.'));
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
