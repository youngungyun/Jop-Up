import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/certificate_repository.dart';
import '../data/mock_certificate_repository.dart';
import '../models/certificate.dart';

final certificateRepositoryProvider = Provider<CertificateRepository>(
  (ref) => MockCertificateRepository(),
  name: 'certificateRepositoryProvider',
);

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

  Future<void> add(String name) async {
    if (state.isLoading) return;
    final repository = ref.read(certificateRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.addCertificate(name);
      return repository.getCertificates();
    });
  }

  Future<void> remove(String id) async {
    if (state.isLoading) return;
    final repository = ref.read(certificateRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.removeCertificate(id);
      return repository.getCertificates();
    });
  }
}
