import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> getProfile();

  /// 서버가 받는 기본 정보는 이름뿐이다(`PUT /api/member/me`).
  Future<void> updateBasicInfo({required String name});
}
