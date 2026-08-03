import '../models/module_profile.dart';

abstract interface class ModuleProfileRepository {
  Future<ModuleProfile> getMyProfile();
}
