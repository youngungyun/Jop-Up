import '../models/certificate.dart';

abstract interface class CertificateRepository {
  Future<List<Certificate>> getCertificates();

  /// 등록할 수 있는 자격증 전체 목록. 서버가 정한 항목 중에서만 고를 수 있다.
  Future<List<CertificateCatalogItem>> getCatalog();

  Future<void> addCertificate(int certificationId);

  Future<void> removeCertificate(int certificationId);
}
