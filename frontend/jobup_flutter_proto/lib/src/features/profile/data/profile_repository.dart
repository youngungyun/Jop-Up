import '../models/profile.dart';

abstract interface class ProfileRepository {
  Future<Profile> getProfile();

  Future<void> updateBasicInfo({
    required String name,
    required String phoneNumber,
  });

  Future<void> updateIntroduction(String introduction);
}
