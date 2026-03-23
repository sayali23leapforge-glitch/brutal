class AdminUser {
  final String uid;
  final String? email; // Phone users won't have email
  final String username;
  final String? profileImage;
  final String gender;
  final int age;
  final String bio;
  final double averageRating;
  final int totalRatings;
  final List<String> followers;
  final List<String> following;
  final String plan; // 'free' or 'premium'
  final DateTime? premiumExpiry;
  final String status; // 'active', 'locked', 'banned'
  final String role; // 'user', 'admin'
  final DateTime createdAt;
  final int dailyRatingsLeft;
  final int totalRatingsGiven;

  AdminUser({
    required this.uid,
    this.email,
    required this.username,
    this.profileImage,
    required this.gender,
    required this.age,
    required this.bio,
    required this.averageRating,
    required this.totalRatings,
    required this.followers,
    required this.following,
    required this.plan,
    this.premiumExpiry,
    required this.status,
    required this.role,
    required this.createdAt,
    required this.dailyRatingsLeft,
    required this.totalRatingsGiven,
  });

  factory AdminUser.fromJson(String uid, Map<dynamic, dynamic> data) {
    int parseInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    double parseDouble(dynamic value, {double fallback = 0.0}) {
      if (value is double) return value;
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? fallback;
    }

    DateTime parseDateTime(dynamic value, {DateTime? fallback}) {
      if (value == null) return fallback ?? DateTime.now();
      return DateTime.tryParse(value.toString()) ?? (fallback ?? DateTime.now());
    }

    List<String> parseStringList(dynamic value) {
      if (value is List) {
        return value.map((entry) => entry.toString()).toList();
      }
      if (value is Map) {
        final items = <String>[];
        value.forEach((key, val) {
          final enabled = val is bool
              ? val
              : (val is num ? val != 0 : val.toString().toLowerCase() == 'true');
          if (enabled) {
            items.add(key.toString());
          }
        });
        return items;
      }
      return [];
    }

    final rawEmail = data['email']?.toString().trim();
    final email = (rawEmail == null || rawEmail.isEmpty) ? null : rawEmail;
    final usernameFromData = (data['username'] ?? data['name'] ?? data['displayName'])
        ?.toString()
        .trim();
    final usernameFromEmail = (email != null && email.contains('@'))
        ? email.split('@').first.trim()
        : '';
    final usernameFallback =
        'user_${uid.length > 6 ? uid.substring(0, 6) : uid}'.toLowerCase();
    final resolvedUsername = (usernameFromData != null && usernameFromData.isNotEmpty)
        ? usernameFromData
        : (usernameFromEmail.isNotEmpty ? usernameFromEmail : usernameFallback);

    return AdminUser(
      uid: uid,
      email: email,
      username: resolvedUsername,
      profileImage: data['profileImage']?.toString(),
      gender: data['gender']?.toString() ?? 'Not specified',
      age: parseInt(data['age']),
      bio: data['bio']?.toString() ?? '',
      averageRating: parseDouble(data['averageRating']),
      totalRatings: parseInt(data['totalRatings']),
      followers: parseStringList(data['followers']),
      following: parseStringList(data['following']),
      plan: data['isPremium'] == true ? 'premium' : 'free',
      premiumExpiry: data['premiumExpiry'] != null ? parseDateTime(data['premiumExpiry']) : null,
      status: data['status']?.toString() ?? 'active',
      role: data['role']?.toString() ?? 'user',
      createdAt: parseDateTime(data['createdAt']),
      dailyRatingsLeft: parseInt(data['dailyRatingsLeft'], fallback: 15),
      totalRatingsGiven: parseInt(data['totalRatingsGiven']),
    );
  }
}

class Rating {
  final String id;
  final String fromUid;
  final String toUsername;
  final int rating;
  final DateTime createdAt;
  final String? fromUsername;

  Rating({
    required this.id,
    required this.fromUid,
    required this.toUsername,
    required this.rating,
    required this.createdAt,
    this.fromUsername,
  });

  factory Rating.fromJson(String id, Map<dynamic, dynamic> data) {
    return Rating(
      id: id,
      fromUid: data['fromUid'] ?? '',
      toUsername: data['toUsername'] ?? '',
      rating: data['rating'] ?? 0,
      createdAt: data['createdAt'] != null ? DateTime.parse(data['createdAt']) : DateTime.now(),
      fromUsername: data['fromUsername'],
    );
  }
}

class Report {
  final String id;
  final String reportedUid;
  final String reporterUid;
  final String reason;
  final String description;
  final String status; // 'pending', 'resolved'
  final DateTime createdAt;
  final String? resolvedBy;
  final String? resolution;

  Report({
    required this.id,
    required this.reportedUid,
    required this.reporterUid,
    required this.reason,
    required this.description,
    required this.status,
    required this.createdAt,
    this.resolvedBy,
    this.resolution,
  });

  factory Report.fromJson(String id, Map<dynamic, dynamic> data) {
    return Report(
      id: id,
      reportedUid: data['reportedUid'] ?? '',
      reporterUid: data['reporterUid'] ?? '',
      reason: data['reason'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'pending',
      createdAt: data['createdAt'] != null ? DateTime.parse(data['createdAt']) : DateTime.now(),
      resolvedBy: data['resolvedBy'],
      resolution: data['resolution'],
    );
  }
}

class DashboardStats {
  final int totalUsers;
  final int activeUsers;
  final int premiumUsers;
  final int totalRatings;
  final int totalReports;
  final Map<String, int> genderDistribution;
  final Map<String, int> ageDistribution;

  DashboardStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.premiumUsers,
    required this.totalRatings,
    required this.totalReports,
    required this.genderDistribution,
    required this.ageDistribution,
  });
}
