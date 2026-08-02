import '../../../core/network/api_client.dart';
import '../models/certificate.dart';
import 'certificate_repository.dart';

/// 실제 백엔드(Spring)를 호출하는 자격증 Repository.
///
/// 등록은 카탈로그의 certificationId로만 가능하다(자유 입력 없음). 진위 확인은
/// 명세(F03)상 mock 처리이며 서버가 verifyStatus로 결과를 내려준다.
class HttpCertificateRepository implements CertificateRepository {
  const HttpCertificateRepository({required this.apiClient});

  static const _minePath = '/api/profile/me/certification';
  static const _catalogPath = '/api/certification';

  final ApiClient apiClient;

  @override
  Future<List<Certificate>> getCertificates() async {
    final response = await apiClient.get(_minePath);
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(Certificate.fromJson)
        .toList(growable: false);
  }

  @override
  Future<List<CertificateCatalogItem>> getCatalog() async {
    final response = await apiClient.get(_catalogPath);
    final data = response.data;
    if (data is! List<Object?>) return const [];

    return data
        .whereType<Map<String, Object?>>()
        .map(CertificateCatalogItem.fromJson)
        .toList(growable: false);
  }

  @override
  Future<void> addCertificate(int certificationId) async {
    await apiClient.post(_minePath, body: {'certificationId': certificationId});
  }

  @override
  Future<void> removeCertificate(int certificationId) async {
    await apiClient.delete('$_minePath/$certificationId');
  }
}
