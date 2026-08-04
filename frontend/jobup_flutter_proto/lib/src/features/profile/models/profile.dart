class Profile {
  const Profile({required this.name});

  final String name;

  Profile copyWith({String? name}) => Profile(name: name ?? this.name);
}
