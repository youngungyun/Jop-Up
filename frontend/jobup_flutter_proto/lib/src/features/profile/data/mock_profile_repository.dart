import '../models/profile.dart';
import 'profile_repository.dart';

/// 프로필 API 연동 전까지 사용하는 메모리 Mock 구현체.
class MockProfileRepository implements ProfileRepository {
  Profile _profile = const Profile(name: '김영희', phoneNumber: '01012345678');

  @override
  Future<Profile> getProfile() async => _profile;

  @override
  Future<void> updateBasicInfo({
    required String name,
    required String phoneNumber,
  }) async {
    _profile = _profile.copyWith(name: name, phoneNumber: phoneNumber);
  }

  @override
  Future<void> updateIntroduction(String introduction) async {
    _profile = _profile.copyWith(introduction: introduction);
  }
}
