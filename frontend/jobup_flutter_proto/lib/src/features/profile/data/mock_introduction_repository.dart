import 'introduction_repository.dart';

/// 위젯 테스트와 오프라인 개발에서 사용하는 메모리 Mock 구현체.
class MockIntroductionRepository implements IntroductionRepository {
  MockIntroductionRepository({this.introduction = ''});

  String introduction;

  @override
  Future<String> getIntroduction() async => introduction;

  @override
  Future<void> updateIntroduction(String value) async {
    introduction = value;
  }
}
