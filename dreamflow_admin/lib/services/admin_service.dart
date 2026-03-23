import 'package:firebase_auth/firebase_auth.dart' as auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/models.dart';

class AdminService {
  late final auth.FirebaseAuth _firebaseAuth;
  late final FirebaseFirestore _firestore;
  late final FirebaseDatabase _database;

  AdminService() {
    _firebaseAuth = auth.FirebaseAuth.instance;
    _firestore = FirebaseFirestore.instance;
    _database = FirebaseDatabase.instance;
  }

  static const Set<String> _adminEmailWhitelist = {
    'admin@dreamflow.com',
  };

  // Auth Methods
  Future<bool> loginAdmin(String email, String password) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();

      final userCredential = await _firebaseAuth.signInWithEmailAndPassword(
        email: normalizedEmail,
        password: password,
      );

      if (userCredential.user != null) {
        final signedInEmail =
            (userCredential.user!.email ?? normalizedEmail).trim().toLowerCase();

        if (_adminEmailWhitelist.contains(signedInEmail)) {
          return true;
        }

        // Check if user is admin
        final isAdmin = await _checkAdminRole(userCredential.user!.uid);
        if (isAdmin) {
          return true;
        }

        // Retry once to avoid immediate post-login race on role reads.
        await Future.delayed(const Duration(milliseconds: 350));
        return _checkAdminRole(userCredential.user!.uid);
      }
      return false;
    } catch (e) {
      print('Login error: $e');
      return false;
    }
  }

  Future<bool> _checkAdminRole(String uid) async {
    try {
      // 1) Realtime DB users node role
      final userRef = _database.ref('users/$uid');
      final userSnapshot = await userRef.get();
      if (userSnapshot.exists && userSnapshot.value is Map) {
        final data = Map<dynamic, dynamic>.from(userSnapshot.value as Map);
        if (data['role']?.toString().toLowerCase() == 'admin') {
          return true;
        }
      }

      // 2) Realtime DB dedicated admins node
      final adminRef = _database.ref('admins/$uid');
      final adminSnapshot = await adminRef.get();
      if (adminSnapshot.exists) {
        if (adminSnapshot.value is bool && adminSnapshot.value == true) {
          return true;
        }
        if (adminSnapshot.value is Map) {
          final adminData = Map<dynamic, dynamic>.from(adminSnapshot.value as Map);
          if (adminData['role']?.toString().toLowerCase() == 'admin' ||
              adminData['isAdmin'] == true) {
            return true;
          }
        }
      }

      // 3) Firestore users/admins role fallback
      final fsUser = await _firestore.collection('users').doc(uid).get();
      if (fsUser.exists &&
          fsUser.data()?['role']?.toString().toLowerCase() == 'admin') {
        return true;
      }

      final fsAdmin = await _firestore.collection('admins').doc(uid).get();
      if (fsAdmin.exists) {
        return true;
      }

      // 4) Whitelisted admin emails fallback
      final email = _firebaseAuth.currentUser?.email?.toLowerCase().trim();
      if (email != null && _adminEmailWhitelist.contains(email)) {
        return true;
      }

      return false;
    } catch (e) {
      print('Error checking admin role: $e');
      return false;
    }
  }

  Future<bool> isCurrentUserAdmin() async {
    final uid = _firebaseAuth.currentUser?.uid;
    if (uid == null) {
      return false;
    }
    return _checkAdminRole(uid);
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
  }

  String? getCurrentAdminUid() {
    return _firebaseAuth.currentUser?.uid;
  }

  String? getCurrentAdminEmail() {
    return _firebaseAuth.currentUser?.email;
  }

  // Dashboard Stats
  Future<DashboardStats> getDashboardStats() async {
    try {
      final usersRef = _database.ref('users');
      final snapshot = await usersRef.get();
      final users = _parseUsersSnapshot(snapshot);

      final int totalUsers = users.length;
      final int activeUsers = users.where((user) => user.status == 'active').length;
      final int premiumUsers = users.where((user) => user.plan == 'premium').length;
      final int totalRatings = users.fold<int>(0, (sum, user) => sum + user.totalRatings);

      final Map<String, int> genderDistribution = {};
      final Map<String, int> ageDistribution = {};

      for (final user in users) {
        final gender = user.gender.trim().isEmpty ? 'Not specified' : user.gender;
        genderDistribution[gender] = (genderDistribution[gender] ?? 0) + 1;

        if (user.age > 0) {
          final ageGroup = _getAgeGroup(user.age);
          ageDistribution[ageGroup] = (ageDistribution[ageGroup] ?? 0) + 1;
        }
      }

      // Get reports count
      final reportsRef = _database.ref('reports');
      final reportsSnapshot = await reportsRef.get();
      final totalReports = reportsSnapshot.exists ? (reportsSnapshot.value as Map).length : 0;

      return DashboardStats(
        totalUsers: totalUsers,
        activeUsers: activeUsers,
        premiumUsers: premiumUsers,
        totalRatings: totalRatings,
        totalReports: totalReports,
        genderDistribution: genderDistribution,
        ageDistribution: ageDistribution,
      );
    } catch (e) {
      print('Error getting dashboard stats: $e');
      return DashboardStats(
        totalUsers: 0,
        activeUsers: 0,
        premiumUsers: 0,
        totalRatings: 0,
        totalReports: 0,
        genderDistribution: {},
        ageDistribution: {},
      );
    }
  }

  // User Management
  Stream<List<AdminUser>> watchAllUsers() {
    final usersRef = _database.ref('users');
    return usersRef.onValue.map((event) {
      return _parseUsersSnapshot(event.snapshot);
    });
  }

  Future<List<AdminUser>> getAllUsers({int limit = 20, int offset = 0}) async {
    try {
      final usersRef = _database.ref('users');
      final snapshot = await usersRef.get();
      final users = _parseUsersSnapshot(snapshot);
      print('Total loaded users: ${users.length}');
      return users;
    } catch (e) {
      print('Error getting users: $e');
      return [];
    }
  }

  List<AdminUser> _parseUsersSnapshot(DataSnapshot snapshot) {
    final Map<String, AdminUser> usersByUid = {};

    if (!snapshot.exists || snapshot.value is! Map) {
      return [];
    }

    final usersData = snapshot.value as Map;
    print('Total users in database: ${usersData.length}');

    for (var entry in usersData.entries) {
      try {
        dynamic rawValue = entry.value;
        if (rawValue is String) {
          rawValue = {
            'username': rawValue,
            'status': 'active',
            'isPremium': false,
            'createdAt': DateTime.now().toIso8601String(),
          };
        }

        if (rawValue is! Map) {
          print('Skipping invalid entry ${entry.key}: ${entry.value.runtimeType}');
          continue;
        }

        final uid = entry.key.toString();
        final user = AdminUser.fromJson(uid, rawValue);
        usersByUid[uid] = user;
      } catch (e) {
        print('Error parsing user ${entry.key}: $e');
      }
    }

    final users = usersByUid.values.toList();
    users.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return users;
  }

  Future<List<AdminUser>> _fetchFirestoreUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      final users = <AdminUser>[];

      for (final doc in snapshot.docs) {
        try {
          final data = doc.data();
          users.add(AdminUser.fromJson(doc.id, data));
        } catch (e) {
          print('Error parsing firestore user ${doc.id}: $e');
        }
      }

      return users;
    } catch (e) {
      print('Error fetching firestore users: $e');
      return [];
    }
  }

  List<AdminUser> _mergeUsersByUid(List<AdminUser> primary, List<AdminUser> secondary) {
    final Map<String, AdminUser> usersByUid = {};

    for (final user in secondary) {
      usersByUid[user.uid] = user;
    }

    for (final user in primary) {
      usersByUid[user.uid] = user;
    }

    final merged = usersByUid.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged;
  }

  Future<int> getTotalUsersCount() async {
    try {
      final usersRef = _database.ref('users');
      final snapshot = await usersRef.get();
      final realtimeUsers = _parseUsersSnapshot(snapshot);
      return realtimeUsers.length;
    } catch (e) {
      print('Error getting total users count: $e');
      return 0;
    }
  }

  Future<bool> lockUser(String uid) async {
    try {
      await _database.ref('users/$uid/status').set('locked');
      return true;
    } catch (e) {
      print('Error locking user: $e');
      return false;
    }
  }

  Future<bool> unlockUser(String uid) async {
    try {
      await _database.ref('users/$uid/status').set('active');
      return true;
    } catch (e) {
      print('Error unlocking user: $e');
      return false;
    }
  }

  Future<bool> banUser(String uid) async {
    try {
      await _database.ref('users/$uid/status').set('banned');
      return true;
    } catch (e) {
      print('Error banning user: $e');
      return false;
    }
  }

  Future<bool> promoteToPremium(String uid, {int days = 30}) async {
    try {
      final expiryDate = DateTime.now().add(Duration(days: days));
      await _database.ref('users/$uid').update({
        'isPremium': true,
        'premiumExpiry': expiryDate.toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error promoting to premium: $e');
      return false;
    }
  }

  Future<bool> demoteToFree(String uid) async {
    try {
      await _database.ref('users/$uid').update({
        'isPremium': false,
        'premiumExpiry': null,
      });
      return true;
    } catch (e) {
      print('Error demoting to free: $e');
      return false;
    }
  }

  Future<bool> softDeleteUser(String uid) async {
    try {
      await _database.ref('users/$uid').update({
        'status': 'deleted',
        'deletedAt': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error deleting user: $e');
      return false;
    }
  }

  // Ratings
  Future<List<Rating>> getUserRatings(String username) async {
    try {
      print('=== Getting Ratings for Username: $username ===');
      final ratingsRef = _database.ref('ratings');
      final snapshot = await ratingsRef.get();
      final List<Rating> ratings = [];
      final normalizedUsername = username.trim().toLowerCase();

      if (snapshot.exists) {
        final ratingsData = snapshot.value as Map;
        print('Total ratings in DB: ${ratingsData.length}');
        for (var entry in ratingsData.entries) {
          final rating = Rating.fromJson(entry.key, entry.value);
          final normalizedRatingUsername = rating.toUsername.trim().toLowerCase();
          print('Rating: toUsername=${rating.toUsername}, checking against=$username');
          if (normalizedRatingUsername == normalizedUsername) {
            ratings.add(rating);
            print('MATCH FOUND! Rating: ${rating.rating}/5');
          }
        }
      } else {
        print('No ratings data exists');
      }

      print('Total ratings found: ${ratings.length}');
      return ratings;
    } catch (e) {
      print('Error getting ratings: $e');
      return [];
    }
  }

  Future<bool> deleteRating(String ratingId) async {
    try {
      await _database.ref('ratings/$ratingId').remove();
      return true;
    } catch (e) {
      print('Error deleting rating: $e');
      return false;
    }
  }

  // Reports
  Future<List<Report>> getAllReports({String filter = 'all'}) async {
    try {
      final reportsRef = _database.ref('reports');
      final snapshot = await reportsRef.get();
      final List<Report> reports = [];

      if (snapshot.exists) {
        final reportsData = snapshot.value as Map;
        for (var entry in reportsData.entries) {
          final report = Report.fromJson(entry.key, entry.value);
          
          if (filter == 'all' || report.status == filter) {
            reports.add(report);
          }
        }
      }

      // Sort by date (newest first)
      reports.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reports;
    } catch (e) {
      print('Error getting reports: $e');
      return [];
    }
  }

  Future<bool> resolveReport(String reportId, String resolution) async {
    try {
      final adminUid = getCurrentAdminUid();
      await _database.ref('reports/$reportId').update({
        'status': 'resolved',
        'resolvedBy': adminUid,
        'resolution': resolution,
      });
      return true;
    } catch (e) {
      print('Error resolving report: $e');
      return false;
    }
  }

  String _getAgeGroup(int age) {
    if (age < 18) return '13-17';
    if (age < 25) return '18-24';
    if (age < 35) return '25-34';
    if (age < 45) return '35-44';
    if (age < 55) return '45-54';
    return '55+';
  }

  int _calculateAgeFromBirthdate(DateTime birthdate) {
    final now = DateTime.now();
    int age = now.year - birthdate.year;
    if (now.month < birthdate.month || 
        (now.month == birthdate.month && now.day < birthdate.day)) {
      age--;
    }
    return age;
  }

  // DEBUG: Dump all users with complete data for diagnostics
  Future<void> debugDumpAllUsers() async {
    try {
      final usersRef = _database.ref('users');
      final snapshot = await usersRef.get();
      
      print('\n=== FIREBASE DATABASE DIAGNOSTIC DUMP ===');
      print('Database Project: brutal-edbd5');
      print('Database URL: https://brutal-edbd5-default-rtdb.firebaseio.com');
      print('Snapshot exists: ${snapshot.exists}');
      
      if (snapshot.exists) {
        final usersData = snapshot.value as Map;
        print('Total entries in database: ${usersData.length}');
        print('\n--- USER DATA ---');
        
        int userCounter = 0;
        List<String> entriesToDelete = [];
        
        for (var entry in usersData.entries) {
          userCounter++;
          
          // Skip and mark for deletion if not a Map
          if (entry.value is! Map) {
            print('\n[$userCounter] UID: ${entry.key} - CORRUPTED ENTRY (type: ${entry.value.runtimeType}), marking for deletion');
            entriesToDelete.add(entry.key);
            continue;
          }
          
          final userData = entry.value as Map;
          print('\n[$userCounter] UID: ${entry.key}');
          print('  Username: ${userData['username'] ?? "N/A"}');
          print('  Email: ${userData['email'] ?? "N/A"}');
          print('  Age: ${userData['age'] ?? "N/A"} (type: ${userData['age'].runtimeType})');
          print('  Birthdate: ${userData['birthdate'] ?? "N/A"} (type: ${userData['birthdate'].runtimeType})');
          print('  Gender: ${userData['gender'] ?? "N/A"}');
          print('  Status: ${userData['status'] ?? "N/A"}');
          print('  isPremium: ${userData['isPremium'] ?? "N/A"}');
          print('  CreatedAt: ${userData['createdAt'] ?? "N/A"}');
          print('  Total Ratings: ${userData['totalRatings'] ?? "N/A"}');
          print('  Photos count: ${userData['photos'] is List ? (userData['photos'] as List).length : "N/A"}');
        }
        
        // Delete corrupted entries
        if (entriesToDelete.isNotEmpty) {
          print('\n--- CLEANING CORRUPTED ENTRIES ---');
          for (String key in entriesToDelete) {
            try {
              await _database.ref('users/$key').remove();
              print('✓ Deleted corrupted entry: $key');
            } catch (e) {
              print('✗ Error deleting $key: $e');
            }
          }
        }
        
        print('\n--- AGE ANALYSIS ---');
        final ageGroupCounts = <String, int>{};
        for (var entry in usersData.entries) {
          // Skip corrupted entries
          if (entry.value is! Map) {
            continue;
          }
          
          final userData = entry.value as Map;
          int age = (userData['age'] ?? 0) as int;
          
          if (age == 0 && userData['birthdate'] != null) {
            try {
              final birthdate = DateTime.parse(userData['birthdate'].toString());
              age = _calculateAgeFromBirthdate(birthdate);
            } catch (e) {
              print('ERROR parsing birthdate: ${userData['birthdate']} - $e');
            }
          }
          
          final ageGroup = _getAgeGroup(age);
          ageGroupCounts[ageGroup] = (ageGroupCounts[ageGroup] ?? 0) + 1;
          
          if (age < 18) {
            print('WARNING: ${userData['username']} has age $age (below minimum)');
          }
        }
        
        print('Age Distribution:');
        ['13-17', '18-24', '25-34', '35-44', '45-54', '55+'].forEach((group) {
          print('  $group: ${ageGroupCounts[group] ?? 0}');
        });
      } else {
        print('No users found in database');
      }
      
      print('========================================\n');
    } catch (e) {
      print('ERROR in debugDumpAllUsers: $e');
    }
  }
}
