class User {
  final String username;
  final int age;
  final String birthdate;
  final List<String> photos;
  final String? bio;
  final String? gender;
  final double averageRating;
  final int totalRatings;
  int dailyRatingsLeft;
  final bool isPremium;
  final String? genderPreference;
  final List<String> followers;
  final List<String> following;
  final String? lastDailyResetTime;
  final List<String> ratedProfiles;

  User({
    required this.username,
    required this.age,
    required this.birthdate,
    required this.photos,
    this.bio,
    this.gender,
    required this.averageRating,
    required this.totalRatings,
    required this.dailyRatingsLeft,
    required this.isPremium,
    this.genderPreference = 'everyone',
    this.followers = const [],
    this.following = const [],
    this.lastDailyResetTime,
    this.ratedProfiles = const [],
  });

  User copyWith({
    String? username,
    int? age,
    String? birthdate,
    List<String>? photos,
    String? bio,
    String? gender,
    double? averageRating,
    int? totalRatings,
    int? dailyRatingsLeft,
    bool? isPremium,
    String? genderPreference,
    List<String>? followers,
    List<String>? following,
    String? lastDailyResetTime,
    List<String>? ratedProfiles,
  }) {
    return User(
      username: username ?? this.username,
      age: age ?? this.age,
      birthdate: birthdate ?? this.birthdate,
      photos: photos ?? this.photos,
      bio: bio ?? this.bio,
      gender: gender ?? this.gender,
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      dailyRatingsLeft: dailyRatingsLeft ?? this.dailyRatingsLeft,
      isPremium: isPremium ?? this.isPremium,
      genderPreference: genderPreference ?? this.genderPreference,
      followers: followers ?? this.followers,
      following: following ?? this.following,
      lastDailyResetTime: lastDailyResetTime ?? this.lastDailyResetTime,
      ratedProfiles: ratedProfiles ?? this.ratedProfiles,
    );
  }
}
