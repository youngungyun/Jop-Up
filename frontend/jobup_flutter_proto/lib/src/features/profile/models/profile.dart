class Profile {
  const Profile({required this.name, required this.phoneNumber});

  final String name;
  final String phoneNumber;

  Profile copyWith({String? name, String? phoneNumber}) => Profile(
    name: name ?? this.name,
    phoneNumber: phoneNumber ?? this.phoneNumber,
  );
}
