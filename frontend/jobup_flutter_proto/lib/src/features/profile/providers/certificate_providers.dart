import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/certificate_repository.dart';
import '../data/http_certificate_repository.dart';
import '../data/mock_certificate_repository.dart';
import '../models/certificate.dart';

final certificateRepositoryProvider = Provider<CertificateRepository>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) {
    return MockCertificateRepository();
  }
  return HttpCertificateRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'certificateRepositoryProvider');

final certificateProvider =
    AsyncNotifierProvider<CertificateController, List<Certificate>>(
      CertificateController.new,
      name: 'certificateProvider',
    );

class CertificateController extends AsyncNotifier<List<Certificate>> {
  @override
  Future<List<Certificate>> build() {
    final repository = ref.watch(certificateRepositoryProvider);
    return repository.getCertificates();
  }

  Future<void> add(int certificationId) async {
    if (state.isLoading) return;
    final repository = ref.read(certificateRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.addCertificate(certificationId);
      return repository.getCertificates();
    });
  }

  Future<void> remove(int certificationId) async {
    if (state.isLoading) return;
    final repository = ref.read(certificateRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.removeCertificate(certificationId);
      return repository.getCertificates();
    });
  }
}

/// 등록 화면에서만 쓰는 카탈로그. 사용자와 무관한 고정 목록이라 단순 조회로 둔다.
final certificateCatalogProvider = FutureProvider<List<CertificateCatalogItem>>(
  (ref) => ref.watch(certificateRepositoryProvider).getCatalog(),
  name: 'certificateCatalogProvider',
);
