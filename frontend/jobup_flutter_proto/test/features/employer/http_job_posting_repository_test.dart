import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/employer/data/http_job_posting_repository.dart';
import 'package:jobup_flutter_proto/src/features/employer/models/job_posting.dart';

void main() {
  test('주소 검색에서 선택한 주소와 행정구역 코드를 공고 등록 요청에 사용한다', () async {
    final apiClient = _JobPostingApiClient();
    final repository = HttpJobPostingRepository(
      apiClient: apiClient,
      employerId: 1,
    );

    await repository.createJobPosting(_draftWithSelectedAddress());

    expect(
      apiClient.postBody,
      containsPair('addressBase', '광주광역시 광산구 하남산단6번로 100'),
    );
    expect(apiClient.postBody, containsPair('bcode', '2920011000'));
    expect(apiClient.postBody, containsPair('sigunguCode', '29200'));
    expect(apiClient.postBody, containsPair('sido', '광주광역시'));
    expect(apiClient.postBody, containsPair('sigungu', '광산구'));
  });

  test('주소 검색 결과의 행정구역 코드가 없으면 임의 기본값으로 등록하지 않는다', () async {
    final apiClient = _JobPostingApiClient();
    final repository = HttpJobPostingRepository(
      apiClient: apiClient,
      employerId: 1,
    );

    await expectLater(
      repository.createJobPosting(_draftWithoutAddressCodes()),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          '검색 결과에서 근무 장소를 선택해 주세요.',
        ),
      ),
    );
    expect(apiClient.postBody, isNull);
  });

  test('공고 수정 API에는 employerId를 제외한 전체 공고 정보를 보낸다', () async {
    final apiClient = _JobPostingApiClient();
    final repository = HttpJobPostingRepository(
      apiClient: apiClient,
      employerId: 1,
    );

    final updated = await repository.updateJobPosting(
      '10',
      _draftWithSelectedAddress(),
    );

    expect(apiClient.putBody, isNot(contains('employerId')));
    expect(apiClient.putBody, containsPair('bcode', '2920011000'));
    expect(updated.id, '10');
    expect(updated.canEdit, isTrue);
  });
}

JobPostingDraft _draftWithSelectedAddress() => JobPostingDraft(
  title: '테스트 공고',
  description: '테스트 상세 설명',
  workStartAt: DateTime(2026, 8, 1, 10),
  workEndAt: DateTime(2026, 8, 1, 14),
  applicationDeadline: DateTime(2026, 7, 31, 18),
  location: '광주광역시 광산구 하남산단6번로 100',
  payType: PayType.fixed,
  payAmount: 60000,
  capacity: 2,
  zipCode: '62224',
  bcode: '2920011000',
  sigunguCode: '29200',
  sido: '광주광역시',
  sigungu: '광산구',
);

JobPostingDraft _draftWithoutAddressCodes() => JobPostingDraft(
  title: '테스트 공고',
  description: '테스트 상세 설명',
  workStartAt: DateTime(2026, 8, 1, 10),
  workEndAt: DateTime(2026, 8, 1, 14),
  applicationDeadline: DateTime(2026, 7, 31, 18),
  location: '직접 입력한 장소',
  payType: PayType.fixed,
  payAmount: 60000,
  capacity: 2,
);

class _JobPostingApiClient implements ApiClient {
  Map<String, Object?>? postBody;
  Map<String, Object?>? putBody;

  @override
  Future<ApiResponse> post(String path, {Object? body}) async {
    expect(path, '/api/job-posts');
    postBody = body as Map<String, Object?>;
    return const ApiResponse(
      statusCode: HttpStatus.created,
      data: null,
      headers: {'location': '/api/job-posts/10'},
    );
  }

  @override
  Future<ApiResponse> get(
    String path, {
    Map<String, Object?> query = const {},
  }) async {
    expect(path, '/api/job-posts/10');
    return const ApiResponse(
      statusCode: HttpStatus.ok,
      data: {
        'id': 10,
        'title': '테스트 공고',
        'description': '테스트 상세 설명',
        'workStartAt': '2026-08-01T10:00:00',
        'workEndAt': '2026-08-01T14:00:00',
        'addressBase': '광주광역시 광산구 하남산단6번로 100',
        'addressDetail': null,
        'bcode': '2920011000',
        'sigunguCode': '29200',
        'sido': '광주광역시',
        'sigungu': '광산구',
        'pay': 60000,
        'recruitCount': 2,
        'applicationDeadline': '2026-07-31T18:00:00',
        'status': 'OPEN',
      },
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
  Future<ApiResponse> put(String path, {Object? body}) async {
    expect(path, '/api/job-posts/10');
    putBody = body as Map<String, Object?>;
    return const ApiResponse(
      statusCode: HttpStatus.noContent,
      data: null,
      headers: {},
    );
  }
}
