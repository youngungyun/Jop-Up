class Profile {
  const Profile({
    required this.name,
    required this.phoneNumber,
    this.introduction = '',
  });

  final String name;
  final String phoneNumber;
  final String introduction;

  Profile copyWith({String? name, String? phoneNumber, String? introduction}) =>
      Profile(
        name: name ?? this.name,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        introduction: introduction ?? this.introduction,
      );
}
