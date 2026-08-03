import 'certificate.dart';
import 'work_experience.dart';
import 'work_preference_option.dart';

class ModuleProfile {
  const ModuleProfile({
    required this.introduction,
    required this.certificates,
    required this.workExperiences,
    required this.preferredWorkTimes,
    required this.preferredWorkConditions,
  });

  factory ModuleProfile.fromJson(Map<String, Object?> json) => ModuleProfile(
    introduction: _introduction(json['introduction']),
    certificates: _list(json['certificationList'], Certificate.fromJson),
    workExperiences: _list(json['experienceList'], WorkExperience.fromJson),
    preferredWorkTimes: _preferences(
      json['preferWorkTimeList'],
      idKey: 'workTimeId',
    ),
    preferredWorkConditions: _preferences(
      json['preferWorkConditionList'],
      idKey: 'workConditionId',
    ),
  );

  final String introduction;
  final List<Certificate> certificates;
  final List<WorkExperience> workExperiences;
  final List<WorkPreferenceOption> preferredWorkTimes;
  final List<WorkPreferenceOption> preferredWorkConditions;

  static String _introduction(Object? value) {
    if (value is! Map<String, Object?>) return '';
    return value['introduction'] as String? ?? '';
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    if (value is! List) return const [];
    return value
        .whereType<Map<String, Object?>>()
        .map(fromJson)
        .toList(growable: false);
  }

  static List<WorkPreferenceOption> _preferences(
    Object? value, {
    required String idKey,
  }) =>
      _list(value, (json) => WorkPreferenceOption.fromJson(json, idKey: idKey));
}
