import '../models/work_experience.dart';
import 'work_experience_repository.dart';

/// 경력 API 연동 전까지 사용하는 메모리 Mock 구현체.
class MockWorkExperienceRepository implements WorkExperienceRepository {
  int _nextId = 3;
  final List<WorkExperience> _items = [
    const WorkExperience(id: '1', title: '마트 진열', period: '3년'),
    const WorkExperience(id: '2', title: '식품 포장', period: '2년'),
  ];

  @override
  Future<List<WorkExperience>> getWorkExperiences() async =>
      List.unmodifiable(_items);

  @override
  Future<void> addWorkExperience({
    required String title,
    required String period,
  }) async {
    _items.add(
      WorkExperience(id: '${_nextId++}', title: title, period: period),
    );
  }

  @override
  Future<void> removeWorkExperience(String id) async {
    _items.removeWhere((item) => item.id == id);
  }
}
