import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../data/http_work_experience_repository.dart';
import '../data/mock_work_experience_repository.dart';
import '../data/work_experience_repository.dart';
import '../models/work_experience.dart';

final workExperienceRepositoryProvider = Provider<WorkExperienceRepository>((
  ref,
) {
  final config = ref.watch(appConfigProvider);
  if (config.useMockAuth) {
    return MockWorkExperienceRepository();
  }
  return HttpWorkExperienceRepository(apiClient: ref.watch(apiClientProvider));
}, name: 'workExperienceRepositoryProvider');

final workExperienceProvider =
    AsyncNotifierProvider<WorkExperienceController, List<WorkExperience>>(
      WorkExperienceController.new,
      name: 'workExperienceProvider',
    );

class WorkExperienceController extends AsyncNotifier<List<WorkExperience>> {
  @override
  Future<List<WorkExperience>> build() {
    final repository = ref.watch(workExperienceRepositoryProvider);
    return repository.getWorkExperiences();
  }

  Future<void> add({required String details, required int workMonth}) async {
    if (state.isLoading) return;
    final repository = ref.read(workExperienceRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.addWorkExperience(
        details: details,
        workMonth: workMonth,
      );
      return repository.getWorkExperiences();
    });
  }

  Future<void> remove(int id) async {
    if (state.isLoading) return;
    final repository = ref.read(workExperienceRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.removeWorkExperience(id);
      return repository.getWorkExperiences();
    });
  }
}
