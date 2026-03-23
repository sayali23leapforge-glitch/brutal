class Profile {
  final String id;
  final String username;
  final int age;
  final List<String> photos;
  final String? bio;

  Profile({
    required this.id,
    required this.username,
    required this.age,
    required this.photos,
    this.bio,
  });
}
