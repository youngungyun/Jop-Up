import 'package:flutter_test/flutter_test.dart';
import 'package:jobup_flutter_proto/src/core/config/app_config.dart';
import 'package:jobup_flutter_proto/src/core/network/api_client.dart';
import 'package:jobup_flutter_proto/src/features/auth/data/auth_token_storage.dart';
import 'package:jobup_flutter_proto/src/features/jobs/data/mock_job_repository.dart';
import 'package:jobup_flutter_proto/src/features/jobs/models/job.dart';

void main() {
  test('API 기본 주소를 명시적으로 주입할 수 있다', () {
    final uri = Uri.parse('https://api.jobup.example');
    final config = AppConfig(apiBaseUri: uri);

    expect(config.apiBaseUri, uri);
  });

  test('성공 응답 범위를 판별한다', () {
    const success = ApiResponse(statusCode: 204, data: null, headers: {});
    const failure = ApiResponse(statusCode: 400, data: null, headers: {});

    expect(success.isSuccessful, isTrue);
    expect(failure.isSuccessful, isFalse);
  });

  test('인증 토큰을 저장하고 제거한다', () async {
    final storage = MemoryAuthTokenStorage();

    await storage.writeAccessToken('access-token');
    expect(await storage.readAccessToken(), 'access-token');

    await storage.clear();
    expect(await storage.readAccessToken(), isNull);
  });

  test('Mock Repository가 필터링된 공고를 반환한다', () async {
    const repository = MockJobRepository();

    final result = await repository.getJobs(filter: JobFilter.today);

    expect(result, isNotEmpty);
    expect(
      result.every((job) => job.filters.contains(JobFilter.today)),
      isTrue,
    );
  });
}
