import '../models/certificate.dart';
import 'certificate_repository.dart';

/// 위젯 테스트와 오프라인 개발에서 사용하는 메모리 Mock 구현체.
class MockCertificateRepository implements CertificateRepository {
  static const _catalog = [
    CertificateCatalogItem(id: 1, name: '운전면허'),
    CertificateCatalogItem(id: 2, name: '한식조리기능사'),
    CertificateCatalogItem(id: 3, name: '지게차운전기능사'),
    CertificateCatalogItem(id: 4, name: '요양보호사'),
  ];

  final List<Certificate> _items = [
    const Certificate(
      id: 1,
      name: '운전면허',
      verifyStatus: CertificateVerifyStatus.verified,
    ),
    const Certificate(id: 2, name: '한식조리기능사'),
  ];

  @override
  Future<List<Certificate>> getCertificates() async =>
      List.unmodifiable(_items);

  @override
  Future<List<CertificateCatalogItem>> getCatalog() async => _catalog;

  @override
  Future<void> addCertificate(int certificationId) async {
    if (_items.any((item) => item.id == certificationId)) return;

    final catalogItem = _catalog.firstWhere(
      (item) => item.id == certificationId,
    );
    _items.add(Certificate(id: catalogItem.id, name: catalogItem.name));
  }

  @override
  Future<void> removeCertificate(int certificationId) async {
    _items.removeWhere((item) => item.id == certificationId);
  }
}
