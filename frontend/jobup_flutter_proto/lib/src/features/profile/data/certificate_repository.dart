import '../models/certificate.dart';

abstract interface class CertificateRepository {
  Future<List<Certificate>> getCertificates();

  Future<void> addCertificate(String name);

  Future<void> removeCertificate(String id);
}
