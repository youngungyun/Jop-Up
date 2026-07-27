import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mock_work_experience_repository.dart';
import '../data/work_experience_repository.dart';
import '../models/work_experience.dart';

final workExperienceRepositoryProvider = Provider<WorkExperienceRepository>(
  (ref) => MockWorkExperienceRepository(),
  name: 'workExperienceRepositoryProvider',
);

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

  Future<void> add({required String title, required String period}) async {
    if (state.isLoading) return;
    final repository = ref.read(workExperienceRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.addWorkExperience(title: title, period: period);
      return repository.getWorkExperiences();
    });
  }

  Future<void> remove(String id) async {
    if (state.isLoading) return;
    final repository = ref.read(workExperienceRepositoryProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await repository.removeWorkExperience(id);
      return repository.getWorkExperiences();
    });
  }
}
