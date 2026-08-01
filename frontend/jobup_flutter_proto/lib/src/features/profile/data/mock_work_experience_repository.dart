import '../models/work_experience.dart';
import 'work_experience_repository.dart';

/// 위젯 테스트와 오프라인 개발에서 사용하는 메모리 Mock 구현체.
class MockWorkExperienceRepository implements WorkExperienceRepository {
  int _nextId = 3;
  final List<WorkExperience> _items = [
    const WorkExperience(id: 1, details: '마트 진열', workMonth: 36),
    const WorkExperience(id: 2, details: '식품 포장', workMonth: 24),
  ];

  @override
  Future<List<WorkExperience>> getWorkExperiences() async =>
      List.unmodifiable(_items);

  @override
  Future<void> addWorkExperience({
    required String details,
    required int workMonth,
  }) async {
    _items.add(
      WorkExperience(id: _nextId++, details: details, workMonth: workMonth),
    );
  }

  @override
  Future<void> removeWorkExperience(int id) async {
    _items.removeWhere((item) => item.id == id);
  }
}
