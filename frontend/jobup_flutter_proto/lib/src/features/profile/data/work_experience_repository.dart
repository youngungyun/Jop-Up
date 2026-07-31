import '../models/work_experience.dart';

abstract interface class WorkExperienceRepository {
  Future<List<WorkExperience>> getWorkExperiences();

  Future<void> addWorkExperience({
    required String details,
    required int workMonth,
  });

  Future<void> removeWorkExperience(int id);
}
