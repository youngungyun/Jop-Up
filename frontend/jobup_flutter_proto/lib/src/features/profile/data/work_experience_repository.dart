import '../models/work_experience.dart';

abstract interface class WorkExperienceRepository {
  Future<List<WorkExperience>> getWorkExperiences();

  Future<void> addWorkExperience({
    required String title,
    required String period,
  });

  Future<void> removeWorkExperience(String id);
}
