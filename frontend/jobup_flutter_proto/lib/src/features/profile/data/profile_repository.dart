import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> getProfile();

  /// 연락처는 계정 식별 정보라 서버가 수정을 받지 않는다(`PUT /api/member/me`는
  /// 이름만 받는다). 화면에서도 읽기 전용으로만 보여 준다.
  Future<void> updateBasicInfo({required String name});
}
