import '../models/certificate.dart';
import 'certificate_repository.dart';

/// 자격증 API 연동 전까지 사용하는 메모리 Mock 구현체.
class MockCertificateRepository implements CertificateRepository {
  int _nextId = 3;
  final List<Certificate> _items = [
    const Certificate(id: '1', name: '운전면허'),
    const Certificate(id: '2', name: '한식조리기능사'),
  ];

  @override
  Future<List<Certificate>> getCertificates() async =>
      List.unmodifiable(_items);

  @override
  Future<void> addCertificate(String name) async {
    _items.add(Certificate(id: '${_nextId++}', name: name));
  }

  @override
  Future<void> removeCertificate(String id) async {
    _items.removeWhere((item) => item.id == id);
  }
}
