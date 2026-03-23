import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'dart:async';
import '../models/user.dart';
import '../models/follow_request.dart';
import '../models/message.dart';
import '../screens/notification_screen.dart';

class AppController extends GetxController {
  // Firebase instances
  late final firebase_auth.FirebaseAuth firebaseAuth;
  late final FirebaseFirestore firebaseFirestore;
  late final FirebaseDatabase firebaseDatabase;
  late final FirebaseStorage firebaseStorage;

  // Authentication state
  Rx<User?> user = Rx<User?>(null);
  RxString currentScreen = 'splash'.obs;
  RxBool startAuthInLoginMode = false.obs;
  RxBool isLoading = false.obs;
  RxString errorMessage = ''.obs;
  RxBool hasEligibleProfilesForRating = false.obs;
  Timer? _startupTimer;

  @override
  void onInit() {
    super.onInit();
    firebaseAuth = firebase_auth.FirebaseAuth.instance;
    firebaseFirestore = FirebaseFirestore.instance;
    firebaseDatabase = FirebaseDatabase.instance;
    firebaseStorage = FirebaseStorage.instance;
  }

  void startSplashFlow() {
    _startupTimer?.cancel();
    startAuthInLoginMode.value = false;
    currentScreen.value = 'splash';
    _startupTimer = Timer(const Duration(seconds: 3), () {
      currentScreen.value = 'landing';
    });
  }

  void openAuth({bool loginMode = false}) {
    startAuthInLoginMode.value = loginMode;
    currentScreen.value = 'auth';
  }

  // Phone Authentication
  RxString phoneVerificationId = ''.obs;
  RxString phoneNumber = ''.obs;

  // Follow requests
  RxList<FollowRequest> followRequests = RxList<FollowRequest>([]);
  RxBool hasUnreadChatMessages = false.obs;
  RxInt unreadChatThreads = 0.obs;

  // Chat messages
  RxMap<String, List<Message>> chatMessages = RxMap<String, List<Message>>({});

  StreamSubscription<DatabaseEvent>? _followRequestsSubscription;
  StreamSubscription<DatabaseEvent>? _chatBadgeSubscription;

  // Initialize with splash screen

  // Phone Authentication Methods
  Future<bool> sendPhoneOTP(String phone) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Format phone number - ensure it's in correct format
      String formattedPhone = phone.replaceAll(
        RegExp(r'[^\d+]'),
        '',
      ); // Remove all non-digits except +

      // Ensure it starts with +
      if (!formattedPhone.startsWith('+')) {
        formattedPhone = '+' + formattedPhone;
      }

      print('DEBUG: Sending OTP to formatted phone: $formattedPhone');
      phoneNumber.value = formattedPhone;

      await firebaseAuth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        timeout: const Duration(
          seconds: 120,
        ), // Increased timeout for reCAPTCHA
        verificationCompleted:
            (firebase_auth.PhoneAuthCredential credential) async {
              print('DEBUG: Phone auto-verified with credential');
              isLoading.value = false;
              // Auto-sign in when verification is automatic
              await firebaseAuth.signInWithCredential(credential);
            },
        verificationFailed: (firebase_auth.FirebaseAuthException e) {
          isLoading.value = false;
          print(
            'ERROR: Phone verification failed - Code: ${e.code}, Message: ${e.message}',
          );

          if (e.code == 'invalid-phone-number') {
            errorMessage.value =
                'Invalid phone number format. Use format: +1234567890';
          } else if (e.code == 'missing-client-identifier') {
            errorMessage.value =
                'Firebase setup incomplete. Enable Phone Auth in Firebase Console.';
          } else if (e.code == 'app-not-authorized') {
            errorMessage.value =
                'App is not authorized for phone auth. Check Firebase settings.';
          } else {
            errorMessage.value =
                'Phone verification failed: ${e.message ?? e.code}';
          }
        },
        codeSent: (String verificationId, int? resendToken) {
          print(
            'DEBUG: SMS code sent successfully. Verification ID: $verificationId',
          );
          isLoading.value = false;
          phoneVerificationId.value = verificationId;
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          print('DEBUG: Auto retrieval timeout reached');
          phoneVerificationId.value = verificationId;
        },
      );

      return true;
    } catch (e) {
      isLoading.value = false;
      print('ERROR sending phone OTP: $e');
      errorMessage.value = 'Failed to send OTP: ${e.toString()}';
      return false;
    }
  }

  Future<bool> verifyPhoneOTP(String otp) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      if (phoneVerificationId.value.isEmpty) {
        throw Exception('Verification ID not found');
      }

      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: phoneVerificationId.value,
        smsCode: otp,
      );

      final userCredential = await firebaseAuth.signInWithCredential(
        credential,
      );

      if (userCredential.user != null) {
        print('DEBUG: Phone OTP verified successfully');
        return true;
      }

      isLoading.value = false;
      return false;
    } catch (e) {
      isLoading.value = false;
      if (e.toString().contains('invalid-verification-code')) {
        errorMessage.value = 'Invalid OTP. Please try again.';
      } else {
        errorMessage.value = 'OTP verification failed: $e';
      }
      print('ERROR verifying phone OTP: $e');
      return false;
    }
  }

  // Auth methods
  void completeAuth() {
    currentScreen.value = 'createProfile';
  }

  void createProfile(User newUser) {
    user.value = newUser;
    currentScreen.value = 'main';
    _startRealtimeBadges();
  }

  // Firebase Authentication Methods
  Future<bool> signUpWithEmail(String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final userCredential = await firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      return userCredential.user != null;
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        errorMessage.value = 'Account already exists with this email';
      } else if (e.code == 'invalid-email') {
        errorMessage.value = 'Invalid email address';
      } else if (e.code == 'weak-password') {
        errorMessage.value = 'Password is too weak (minimum 6 characters)';
      } else {
        errorMessage.value = e.message ?? 'Sign up failed';
      }
      return false;
    } catch (e) {
      errorMessage.value = 'An error occurred: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> loginWithEmail(String email, String password) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final userCredential = await firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        // Load user profile from database
        await loadUserProfile(userCredential.user!.uid);
        return true;
      }
      return false;
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        errorMessage.value =
            'Account not registered. Please create an account first';
      } else if (e.code == 'wrong-password') {
        errorMessage.value = 'Incorrect password';
      } else if (e.code == 'invalid-email') {
        errorMessage.value = 'Invalid email address';
      } else if (e.code == 'user-disabled') {
        errorMessage.value = 'This account has been disabled';
      } else {
        errorMessage.value = e.message ?? 'Login failed';
      }
      return false;
    } catch (e) {
      errorMessage.value = 'An error occurred: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> saveUserProfile(User userData) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';
      final uid = firebaseAuth.currentUser?.uid;

      if (uid == null) {
        throw Exception('User not authenticated');
      }

      final userRef = firebaseDatabase.ref('users/$uid');
      final existingSnapshot = await userRef.get();
      final existingCreatedAt =
          existingSnapshot.exists && existingSnapshot.value is Map
          ? (Map<dynamic, dynamic>.from(
              existingSnapshot.value as Map,
            )['createdAt']?.toString())
          : null;
      final nowIso = DateTime.now().toIso8601String();

      // DEBUG: Log the data being saved
      print('=== SAVING USER PROFILE TO FIREBASE ===');
      print('UID: $uid');
      print('Username: ${userData.username}');
      print('Age: ${userData.age}');
      print('Birthdate: ${userData.birthdate}');
      print('Gender: ${userData.gender}');
      print('Email: ${firebaseAuth.currentUser?.email}');
      print('Photos count: ${userData.photos.length}');
      print('CreatedAt: ${existingCreatedAt ?? nowIso}');
      print('=======================================');

      final profileData = {
        'username': userData.username,
        'email': firebaseAuth.currentUser?.email,
        'phoneNumber': firebaseAuth.currentUser?.phoneNumber,
        'age': userData.age,
        'gender': userData.gender,
        'bio': userData.bio ?? '',
        'birthdate': userData.birthdate,
        'photos': userData.photos,
        'photoUrls': userData.photos,
        'isPremium': userData.isPremium,
        'dailyRatingsLeft': userData.dailyRatingsLeft,
        'averageRating': userData.averageRating,
        'totalRatings': userData.totalRatings,
        'genderPreference': userData.genderPreference ?? 'everyone',
        'status': 'active',
        'createdAt': existingCreatedAt ?? nowIso,
        'updatedAt': nowIso,
      };

      bool rtdbSaved = false;
      bool firestoreSaved = false;

      try {
        await userRef.set(profileData);
        rtdbSaved = true;
      } catch (e) {
        errorMessage.value = 'Realtime Database save failed: $e';
        print('✗ RTDB save failed: $e');
      }

      try {
        await firebaseFirestore.collection('users').doc(uid).set({
          ...profileData,
          'id': uid,
        }, SetOptions(merge: true));
        firestoreSaved = true;
      } catch (e) {
        errorMessage.value = 'Firestore save failed: $e';
        print('✗ Firestore save failed: $e');
      }

      if (!rtdbSaved) {
        return false;
      }

      if (!firestoreSaved) {
        print(
          'DEBUG: Firestore sync skipped/failed, but RTDB profile saved successfully',
        );
      }

      print(
        '✓ Profile saved successfully to Firebase for user: ${userData.username}',
      );
      user.value = userData;
      return true;
    } catch (e) {
      print('✗ FAILED to save profile: $e');
      errorMessage.value = 'Failed to save profile: $e';
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadUserProfile(String uid) async {
    try {
      final userRef = firebaseDatabase.ref('users/$uid');
      final snapshot = await userRef.get();

      print('=== LOADING USER PROFILE FROM FIREBASE ===');
      print('UID: $uid');
      print('Snapshot exists: ${snapshot.exists}');

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;

        print('Firebase data keys: ${data.keys.toList()}');
        print(
          'Firebase age value: ${data['age']} (type: ${data['age'].runtimeType})',
        );
        print(
          'Firebase birthdate value: ${data['birthdate']} (type: ${data['birthdate'].runtimeType})',
        );
        print('Firebase gender value: ${data['gender']}');
        print('Firebase email value: ${data['email']}');

        // Convert photos from dynamic list to string list
        List<String> photos = [];
        if (data['photos'] != null && data['photos'] is List) {
          photos = List<String>.from(
            (data['photos'] as List).map((p) => p.toString()),
          );
        }

        // Check if 24 hours have passed for daily limit reset
        int dailyRatingsLeft = (data['dailyRatingsLeft'] is int)
            ? data['dailyRatingsLeft']
            : int.tryParse(data['dailyRatingsLeft'].toString()) ?? 15;
        String? lastResetTime = data['lastDailyResetTime'] as String?;

        if (lastResetTime != null) {
          final last = DateTime.parse(lastResetTime);
          final now = DateTime.now();
          final diff = now.difference(last);

          // If 24 hours or more have passed, reset the limit
          if (diff.inHours >= 24) {
            dailyRatingsLeft = 15;
            lastResetTime = now.toIso8601String();
            // Update Firebase with reset values
            await userRef.update({
              'dailyRatingsLeft': 15,
              'lastDailyResetTime': lastResetTime,
            });
            print('DEBUG: Daily limit reset for user $uid');
          }
        } else {
          // First time or no reset time, set it now
          lastResetTime = DateTime.now().toIso8601String();
          await userRef.update({'lastDailyResetTime': lastResetTime});
        }

        user.value = User(
          username: data['username'] ?? 'User',
          age: (data['age'] is int)
              ? data['age']
              : int.tryParse(data['age'].toString()) ?? 0,
          gender: data['gender'] ?? 'Other',
          bio: data['bio'] ?? '',
          photos: photos,
          isPremium: data['isPremium'] ?? false,
          dailyRatingsLeft: dailyRatingsLeft,
          birthdate: data['birthdate'] ?? '2000-01-01',
          averageRating: data['averageRating'] != null
              ? double.tryParse(data['averageRating'].toString()) ?? 0.0
              : 0.0,
          totalRatings: (data['totalRatings'] is int)
              ? data['totalRatings']
              : int.tryParse(data['totalRatings'].toString()) ?? 0,
          genderPreference: data['genderPreference'] ?? 'everyone',
          followers: data['followers'] != null
              ? List<String>.from(data['followers'] as List)
              : [],
          following: data['following'] != null
              ? List<String>.from(data['following'] as List)
              : [],
          lastDailyResetTime: lastResetTime,
          ratedProfiles: data['ratedProfiles'] != null
              ? List<String>.from(data['ratedProfiles'] as List)
              : [],
        );

        print('✓ User profile loaded successfully');
        print(
          'Loaded age: ${user.value!.age}, Loaded birthdate: ${user.value!.birthdate}',
        );
        print('========================================');
        _startRealtimeBadges();
      } else {
        print('✗ No profile exists for user: $uid');
        print('========================================');
        // If no profile exists, set user to null so they go to create profile screen
        user.value = null;
      }
    } catch (e) {
      errorMessage.value = 'Failed to load profile: $e';
      // Set to null so user goes to create profile screen instead of showing default
      user.value = null;
    }
  }

  /// Refresh current user's data from Firebase (to get latest ratings, etc.)
  Future<void> refreshUserData() async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid != null) {
        await loadUserProfile(uid);
      }
    } catch (e) {
      print('Error refreshing user data: $e');
    }
  }

  // Logout
  void logout() {
    _stopRealtimeBadges();
    user.value = null;
    followRequests.clear();
    chatMessages.clear();
    hasUnreadChatMessages.value = false;
    unreadChatThreads.value = 0;
    startAuthInLoginMode.value = false;
    currentScreen.value = 'landing';
  }

  Future<bool> updateSubscriptionPlan({required bool isPremium}) async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid == null || user.value == null) {
        throw Exception('User not authenticated');
      }

      final nowIso = DateTime.now().toIso8601String();
      final freeDailyLimit = 15;
      final previousUser = user.value!;

      if (isPremium) {
        user.value = previousUser.copyWith(isPremium: true);
      } else {
        user.value = previousUser.copyWith(
          isPremium: false,
          dailyRatingsLeft: freeDailyLimit,
          lastDailyResetTime: nowIso,
        );
      }

      final updates = <String, dynamic>{
        'isPremium': isPremium,
        'updatedAt': nowIso,
      };

      if (!isPremium) {
        updates['dailyRatingsLeft'] = freeDailyLimit;
        updates['lastDailyResetTime'] = nowIso;
      }

      await firebaseDatabase.ref('users/$uid').update(updates);

      await firebaseFirestore.collection('users').doc(uid).set({
        ...updates,
        'id': uid,
      }, SetOptions(merge: true));

      return true;
    } catch (e) {
      // Roll back optimistic update when persistence fails
      if (user.value != null) {
        try {
          await refreshUserData();
        } catch (_) {}
      }
      errorMessage.value = 'Failed to update plan: $e';
      return false;
    }
  }

  @override
  void onClose() {
    _startupTimer?.cancel();
    _stopRealtimeBadges();
    super.onClose();
  } 

  void markMessagesViewed() {
    hasUnreadChatMessages.value = false;
    unreadChatThreads.value = 0;
  }

  void _startRealtimeBadges() {
    final currentUid = firebaseAuth.currentUser?.uid;
    if (currentUid == null) {
      return;
    }

    _followRequestsSubscription?.cancel();
    _chatBadgeSubscription?.cancel();

    _followRequestsSubscription = firebaseDatabase
        .ref('followRequests')
        .onValue
        .listen((event) {
          try {
            final requests = <FollowRequest>[];
            final data = _toStringKeyedMap(event.snapshot.value);

            if (data != null) {
              for (final entry in data.entries) {
                final requestData = _toStringKeyedMap(entry.value);
                if (requestData == null) {
                  continue;
                }

                try {
                  final request = FollowRequest.fromJson(
                    entry.key,
                    Map<dynamic, dynamic>.from(requestData),
                  );

                  if ((request.toUid == currentUid &&
                          request.status == FollowRequestStatus.pending) ||
                      (request.fromUid == currentUid &&
                          request.status ==
                              FollowRequestStatus.awaitingConfirmation)) {
                    requests.add(request);
                  }
                } catch (_) {
                  continue;
                }
              }
            }

            followRequests.value = requests;
          } catch (_) {}
        });

    _chatBadgeSubscription = firebaseDatabase.ref('chats').onValue.listen((
      event,
    ) {
      final chats = _toStringKeyedMap(event.snapshot.value);
      if (chats == null) {
        hasUnreadChatMessages.value = false;
        unreadChatThreads.value = 0;
        return;
      }

      int unread = 0;
      for (final entry in chats.entries) {
        final chatId = entry.key;
        final parts = chatId.split('_');
        if (parts.length != 2 ||
            (parts[0] != currentUid && parts[1] != currentUid)) {
          continue;
        }

        final chatData = _toStringKeyedMap(entry.value);
        if (chatData == null) {
          continue;
        }

        final lastSender = (chatData['lastMessageSender'] ?? '').toString();
        final lastMessage = (chatData['lastMessage'] ?? '').toString().trim();
        if (lastMessage.isEmpty || lastSender.isEmpty) {
          continue;
        }

        if (lastSender != currentUid) {
          unread++;
        }
      }

      unreadChatThreads.value = unread;
      hasUnreadChatMessages.value = unread > 0;
    });
  }

  void _stopRealtimeBadges() {
    _followRequestsSubscription?.cancel();
    _followRequestsSubscription = null;
    _chatBadgeSubscription?.cancel();
    _chatBadgeSubscription = null;
  }

  // Show notification modal
  void showNotificationModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          NotificationScreen(onClose: () => Navigator.pop(context)),
    );
  }

  /// Upload photos to Firebase Storage and return download URLs
  Future<List<String>> uploadPhotos(List<File> photoFiles) async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      List<String> photoUrls = [];

      for (int i = 0; i < photoFiles.length; i++) {
        final file = photoFiles[i];
        final fileName =
            'photo_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        final ref = firebaseStorage.ref('users/$uid/photos/$fileName');

        // Upload file
        await ref.putFile(file);

        // Get download URL
        final url = await ref.getDownloadURL();
        photoUrls.add(url);
      }

      return photoUrls;
    } catch (e) {
      print('Error uploading photos: $e');
      errorMessage.value = 'Failed to upload photos: $e';
      return [];
    }
  }

  /// Fetch all user profiles except the current user, filtered by gender preference
  Future<List<User>> fetchOtherUsersForRating() async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      final currentUser = user.value;
      final ratedProfileIds = <String>{};

      // Check if 24 hours have passed and reset daily limit
      if (currentUser != null && !currentUser.isPremium) {
        String? lastResetTime = currentUser.lastDailyResetTime;
        if (lastResetTime != null) {
          try {
            final last = DateTime.parse(lastResetTime);
            final now = DateTime.now();
            final diff = now.difference(last);

            if (diff.inHours >= 24) {
              // Reset the daily limit
              user.value = user.value!.copyWith(
                dailyRatingsLeft: 15,
                lastDailyResetTime: now.toIso8601String(),
              );
              // Update Firebase
              await firebaseDatabase.ref('users/$currentUid').update({
                'dailyRatingsLeft': 15,
                'lastDailyResetTime': now.toIso8601String(),
              });
              print(
                'DEBUG: Daily limit automatically reset after 24 hours - now has 15 ratings',
              );
            }
          } catch (e) {
            print('ERROR parsing lastDailyResetTime: $e');
          }
        }
      }

      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();
      print(
        'DEBUG: RTDB users snapshot exists=${snapshot.exists}, type=${snapshot.value.runtimeType}',
      );

      List<User> users = [];
      List<User> allUnratedUsers = [];
      List<User> allOtherUsers = [];
      int eligibleProfilesCount = 0;

      if (snapshot.exists && snapshot.value is Map) {
        final data = snapshot.value as Map;
        data.forEach((key, value) {
          try {
            final Map<dynamic, dynamic> userData;
            if (value is Map) {
              userData = Map<dynamic, dynamic>.from(value);
            } else if (value is String) {
              userData = {
                'username': value,
                'gender': 'Other',
                'bio': '',
                'photos': <String>[],
                'isPremium': false,
                'dailyRatingsLeft': 15,
                'birthdate': '2000-01-01',
                'averageRating': 0.0,
                'totalRatings': 0,
                'age': 0,
              };
              print(
                'DEBUG: Converted legacy string user entry $key into fallback profile',
              );
            } else {
              print('Skipping invalid user entry $key: ${value.runtimeType}');
              return;
            }

            final profileUid = key.toString();
            final emailValue = (userData['email'] ?? '').toString().trim();
            final generatedName = emailValue.contains('@')
                ? emailValue.split('@').first
                : 'User ${profileUid.length > 6 ? profileUid.substring(0, 6) : profileUid}';
            final profileUsername =
                ((userData['username'] ??
                        userData['name'] ??
                        userData['displayName'])
                    ?.toString()
                    .trim() ??
                generatedName);

            // Convert photos from dynamic list to string list
            List<String> photos = [];
            if (userData['photos'] != null && userData['photos'] is List) {
              photos = List<String>.from(
                (userData['photos'] as List).map((p) => p.toString()),
              );
            } else if (userData['photoUrls'] != null &&
                userData['photoUrls'] is List) {
              photos = List<String>.from(
                (userData['photoUrls'] as List).map((p) => p.toString()),
              );
            }

            final profileGender = (userData['gender'] ?? 'Other').toString();

            final fetchedUser = User(
              username: profileUsername,
              age: (userData['age'] is int)
                  ? userData['age']
                  : int.tryParse(userData['age'].toString()) ?? 0,
              gender: profileGender,
              bio: userData['bio'] ?? '',
              photos: photos,
              isPremium: userData['isPremium'] ?? false,
              dailyRatingsLeft: (userData['dailyRatingsLeft'] is int)
                  ? userData['dailyRatingsLeft']
                  : int.tryParse(userData['dailyRatingsLeft'].toString()) ?? 10,
              birthdate: userData['birthdate'] ?? '2000-01-01',
              averageRating: userData['averageRating'] != null
                  ? double.tryParse(userData['averageRating'].toString()) ?? 0.0
                  : 0.0,
              totalRatings: (userData['totalRatings'] is int)
                  ? userData['totalRatings']
                  : int.tryParse(userData['totalRatings'].toString()) ?? 0,
            );

            allOtherUsers.add(fetchedUser);

            eligibleProfilesCount++;

            users.add(fetchedUser);
            allUnratedUsers.add(fetchedUser);
          } catch (e, st) {
            print('Error parsing user data: $e');
            print('Error parsing user data stack: $st');
          }
        });
      } else {
        print('DEBUG: No users found in RTDB for rating feed');
      }

      // New user fallback: if no rating history, show available unrated profiles
      // even when strict preference filtering returns nothing.
      if (users.isEmpty && allUnratedUsers.isNotEmpty) {
        users = allUnratedUsers;
        print(
          'DEBUG: New user fallback applied - showing ${users.length} profiles',
        );
      }

      // Final fallback for brand-new users: show any other valid profile
      // if filtering produced nothing but other profiles exist.
      if (users.isEmpty && allOtherUsers.isNotEmpty) {
        users = allOtherUsers;
        print(
          'DEBUG: Final new-user fallback applied - showing ${users.length} profiles',
        );
      }

      print(
        'DEBUG: Rate feed results => users=${users.length}, eligible=$eligibleProfilesCount, '
        'allOther=${allOtherUsers.length}',
      );

      hasEligibleProfilesForRating.value = eligibleProfilesCount > 0;

      return users;
    } catch (e, st) {
      print('Error fetching users: $e');
      print('Error fetching users stack: $st');
      final errorText = e.toString();
      if (errorText.toLowerCase().contains('permission_denied') ||
          errorText.toLowerCase().contains('permission denied')) {
        errorMessage.value = 'Database read permission denied for users list';
      } else {
        errorMessage.value = 'Failed to load profiles: $e';
      }
      hasEligibleProfilesForRating.value = false;
      return [];
    }
  }

  /// Submit a rating for another user
  Future<bool> submitRating(String targetUsername, int rating) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      print('DEBUG: Submitting rating for $targetUsername with rating $rating');

      // Find the target user's UID by username
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? targetUid;
      String targetProfileVersion = '';

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        print('DEBUG: Total users in database = ${data.length}');

        for (var entry in data.entries) {
          if (entry.value is! Map) {
            continue;
          }
          final userData = Map<dynamic, dynamic>.from(entry.value as Map);
          final username = userData['username'] ?? '';
          print(
            'DEBUG: Checking user $username against target $targetUsername',
          );

          if (username == targetUsername) {
            targetUid = entry.key;
            targetProfileVersion =
                (userData['updatedAt'] ?? userData['createdAt'] ?? '')
                    .toString();
            print('DEBUG: Found target user! UID = $targetUid');
            break;
          }
        }
      }

      if (targetUid == null) {
        print('DEBUG: Target user not found!');
        throw Exception('Target user not found');
      }

      // Get target user's current rating data
      final targetUserRef = firebaseDatabase.ref('users/$targetUid');
      final targetSnapshot = await targetUserRef.get();

      double currentAverageRating = 0.0;
      int currentTotalRatings = 0;

      if (targetSnapshot.exists) {
        final targetData = targetSnapshot.value as Map<dynamic, dynamic>;
        currentAverageRating = targetData['averageRating'] != null
            ? double.tryParse(targetData['averageRating'].toString()) ?? 0.0
            : 0.0;
        currentTotalRatings = (targetData['totalRatings'] is int)
            ? targetData['totalRatings']
            : int.tryParse(targetData['totalRatings'].toString()) ?? 0;
      }

      // Calculate new average rating
      double newAverageRating =
          (currentAverageRating * currentTotalRatings + rating) /
          (currentTotalRatings + 1);
      int newTotalRatings = currentTotalRatings + 1;

      print(
        'DEBUG: Old rating: $currentAverageRating/$currentTotalRatings, New rating: $newAverageRating/$newTotalRatings',
      );

      // Update target user's rating stats
      await targetUserRef.update({
        'averageRating': newAverageRating,
        'totalRatings': newTotalRatings,
      });

      print('DEBUG: Updated target user ratings');

      // Add to current user's ratedProfiles list
      final currentUserRef = firebaseDatabase.ref('users/$currentUid');
      List<String> ratedProfiles = [];
      Map<String, String> ratedProfileVersions = {};
      if (user.value != null) {
        ratedProfiles = List<String>.from(user.value!.ratedProfiles);
      }

      final currentUserSnapshot = await currentUserRef.get();
      if (currentUserSnapshot.exists && currentUserSnapshot.value is Map) {
        final currentUserData = Map<dynamic, dynamic>.from(
          currentUserSnapshot.value as Map,
        );
        final storedVersions = currentUserData['ratedProfileVersions'];
        if (storedVersions is Map) {
          ratedProfileVersions = storedVersions.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          );
        }
      }

      if (!ratedProfiles.contains(targetUid)) {
        ratedProfiles.add(targetUid);
      }
      if (targetUid != null && targetProfileVersion.isNotEmpty) {
        ratedProfileVersions[targetUid] = targetProfileVersion;
      }
      await currentUserRef.update({
        'ratedProfiles': ratedProfiles,
        'ratedProfileVersions': ratedProfileVersions,
      });
      print(
        'DEBUG: Added $targetUid to ratedProfiles with version $targetProfileVersion',
      );

      // Update local rated profiles for both premium and free users
      if (user.value != null) {
        user.value = user.value!.copyWith(ratedProfiles: ratedProfiles);
      }

      // Decrease current user's daily ratings left
      if (user.value != null && !user.value!.isPremium) {
        final newDailyRatingsLeft = user.value!.dailyRatingsLeft - 1;
        await firebaseDatabase
            .ref('users/$currentUid/dailyRatingsLeft')
            .set(newDailyRatingsLeft);

        // Update local user object with both new daily ratings and rated profiles
        user.value = user.value!.copyWith(
          dailyRatingsLeft: newDailyRatingsLeft,
          ratedProfiles: ratedProfiles,
        );

        print('DEBUG: Updated daily ratings left to $newDailyRatingsLeft');
      }

      print('DEBUG: Rating submitted successfully!');
      return true;
    } catch (e) {
      print('ERROR submitting rating: $e');
      errorMessage.value = 'Failed to submit rating: $e';
      return false;
    }
  }

  /// Update user's gender preference
  Future<void> updateUserPreference(String preference) async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid == null) {
        throw Exception('User not authenticated');
      }

      await firebaseDatabase.ref('users/$uid/genderPreference').set(preference);

      // Update local user object
      if (user.value != null) {
        user.value = user.value!.copyWith(genderPreference: preference);
      }
    } catch (e) {
      errorMessage.value = 'Failed to update preference: $e';
    }
  }

  /// Reset user's rating statistics (admin/test function)
  Future<void> resetUserRatings() async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid == null) {
        throw Exception('User not authenticated');
      }

      await firebaseDatabase.ref('users/$uid').update({
        'averageRating': 0.0,
        'totalRatings': 0,
      });

      // Update local user object
      if (user.value != null) {
        user.value = user.value!.copyWith(averageRating: 0.0, totalRatings: 0);
      }

      print('DEBUG: User ratings reset to 0');
    } catch (e) {
      print('ERROR resetting ratings: $e');
      errorMessage.value = 'Failed to reset ratings: $e';
    }
  }

  /// Delete user profile
  Future<void> deleteUserProfile() async {
    try {
      final uid = firebaseAuth.currentUser?.uid;
      if (uid == null) {
        throw Exception('User not authenticated');
      }

      // Step 1: Delete profile from database
      final userRef = firebaseDatabase.ref('users/$uid');
      await userRef.remove();

      // Step 2: Clear local user data (but DON'T sign out from Firebase)
      user.value = null;

      // Step 3: Navigate to create profile screen
      currentScreen.value = 'createProfile';
    } catch (e) {
      errorMessage.value = 'Failed to delete profile: $e';
    }
  }

  // ==================== FOLLOW REQUEST METHODS ====================

  /// Send a follow request to another user
  /// Toggle follow status (follow or unfollow)
  /// Returns true if now following, false if now unfollowing
  Future<bool> toggleFollow(String targetUsername) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null || user.value == null) {
        throw Exception('User not authenticated');
      }

      // Find target user by username and get their data
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? targetUid;
      Map<dynamic, dynamic>? targetUserData;

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        for (var entry in data.entries) {
          final userData = entry.value as Map<dynamic, dynamic>;
          if (userData['username'] == targetUsername) {
            targetUid = entry.key as String;
            targetUserData = userData;
            break;
          }
        }
      }

      if (targetUid == null || targetUserData == null) {
        throw Exception('User not found');
      }

      // Get current user's following list
      final currentUserRef = firebaseDatabase.ref('users/$currentUid');
      final currentUserSnapshot = await currentUserRef.get();

      List<String> currentFollowing = [];
      if (currentUserSnapshot.exists) {
        final userData = currentUserSnapshot.value as Map<dynamic, dynamic>;
        if (userData['following'] != null && userData['following'] is List) {
          currentFollowing = List<String>.from(userData['following'] as List);
        }
      }

      // Get target user's followers list
      final targetUserRef = firebaseDatabase.ref('users/$targetUid');
      final targetUserSnapshot = await targetUserRef.get();

      List<String> targetFollowers = [];
      if (targetUserSnapshot.exists) {
        final userData = targetUserSnapshot.value as Map<dynamic, dynamic>;
        if (userData['followers'] != null && userData['followers'] is List) {
          targetFollowers = List<String>.from(userData['followers'] as List);
        }
      }

      // Check if already following
      bool isFollowing = currentFollowing.contains(targetUid);

      if (isFollowing) {
        // UNFOLLOW: remove from both lists and delete follow request
        currentFollowing.removeWhere((uid) => uid == targetUid);
        targetFollowers.removeWhere((uid) => uid == currentUid);

        // Also remove any follow request entry
        final requestsRef = firebaseDatabase.ref('followRequests');
        final requestsSnapshot = await requestsRef.get();
        if (requestsSnapshot.exists) {
          final requestsData = requestsSnapshot.value as Map<dynamic, dynamic>;
          for (var entry in requestsData.entries) {
            final requestData = entry.value as Map<dynamic, dynamic>;
            if (requestData['fromUid'] == currentUid &&
                requestData['toUid'] == targetUid) {
              await requestsRef.child(entry.key as String).remove();
              break;
            }
          }
        }

        print('DEBUG: Unfollowing $targetUsername');
      } else {
        // FOLLOW: add to both lists AND create follow request notification
        currentFollowing.add(targetUid);
        targetFollowers.add(currentUid);

        // Create follow request entry for notification
        final requestRef = firebaseDatabase.ref('followRequests').push();
        final request = FollowRequest(
          id: requestRef.key!,
          fromUsername: user.value!.username,
          fromUid: currentUid,
          toUsername: targetUsername,
          toUid: targetUid,
          age: user.value!.age,
          photo: user.value!.photos.isNotEmpty ? user.value!.photos.first : '',
          timestamp: DateTime.now().toIso8601String(),
          status: FollowRequestStatus.pending,
        );
        await requestRef.set(request.toJson());

        print('DEBUG: Following $targetUsername and created follow request');
      }

      // Update Firebase followers/following
      await currentUserRef.update({'following': currentFollowing});
      await targetUserRef.update({'followers': targetFollowers});

      // Refresh current user data
      await refreshUserData();

      return !isFollowing; // Return true if now following, false if now unfollowing
    } catch (e) {
      print('ERROR toggling follow: $e');
      errorMessage.value = 'Failed to toggle follow: $e';
      return false;
    }
  }

  /// Legacy method for compatibility - use toggleFollow instead
  Future<bool> sendFollowRequest(String targetUsername) async {
    return toggleFollow(targetUsername);
  }

  /// Check if current user has mutual follow with target user
  /// Mutual follow means both users follow each other
  Future<bool> hasMutualFollow(String targetUsername) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        return false;
      }

      // Find target user's UID
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? targetUid;

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        for (var entry in data.entries) {
          final userData = entry.value as Map<dynamic, dynamic>;
          if (userData['username'] == targetUsername) {
            targetUid = entry.key as String;
            break;
          }
        }
      }

      if (targetUid == null) {
        return false;
      }

      // Get current user's following list
      final currentUserRef = firebaseDatabase.ref('users/$currentUid');
      final currentUserSnapshot = await currentUserRef.get();

      bool currentUserFollowsTarget = false;
      if (currentUserSnapshot.exists) {
        final userData = currentUserSnapshot.value as Map<dynamic, dynamic>;
        if (userData['following'] != null && userData['following'] is List) {
          final following = List<String>.from(userData['following'] as List);
          currentUserFollowsTarget = following.contains(targetUid);
        }
      }

      // Get target user's following list
      final targetUserRef = firebaseDatabase.ref('users/$targetUid');
      final targetUserSnapshot = await targetUserRef.get();

      bool targetUserFollowsCurrentUser = false;
      if (targetUserSnapshot.exists) {
        final userData = targetUserSnapshot.value as Map<dynamic, dynamic>;
        if (userData['following'] != null && userData['following'] is List) {
          final following = List<String>.from(userData['following'] as List);
          targetUserFollowsCurrentUser = following.contains(currentUid);
        }
      }

      // Mutual follow means both follow each other
      return currentUserFollowsTarget && targetUserFollowsCurrentUser;
    } catch (e) {
      print('ERROR checking mutual follow: $e');
      return false;
    }
  }

  /// Check if current user is following target user (one-way)
  Future<bool> isFollowing(String targetUsername) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        return false;
      }

      // Find target user's UID
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? targetUid;

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        for (var entry in data.entries) {
          final userData = entry.value as Map<dynamic, dynamic>;
          if (userData['username'] == targetUsername) {
            targetUid = entry.key as String;
            break;
          }
        }
      }

      if (targetUid == null) {
        return false;
      }

      // Get current user's following list
      final currentUserRef = firebaseDatabase.ref('users/$currentUid');
      final currentUserSnapshot = await currentUserRef.get();

      if (currentUserSnapshot.exists) {
        final userData = currentUserSnapshot.value as Map<dynamic, dynamic>;
        if (userData['following'] != null && userData['following'] is List) {
          final following = List<String>.from(userData['following'] as List);
          return following.contains(targetUid);
        }
      }

      return false;
    } catch (e) {
      print('ERROR checking if following: $e');
      return false;
    }
  }

  /// Get all follow requests for current user
  Future<List<FollowRequest>> getFollowRequests() async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      final requestsRef = firebaseDatabase.ref('followRequests');
      final snapshot = await requestsRef.get();

      List<FollowRequest> requests = [];

      if (snapshot.exists) {
        final data = snapshot.value as Map<dynamic, dynamic>;
        for (var entry in data.entries) {
          final requestData = entry.value as Map<dynamic, dynamic>;
          final request = FollowRequest.fromJson(
            entry.key as String,
            requestData,
          );

          // Include requests where current user is receiver (pending) or sender (awaiting confirmation)
          if ((request.toUid == currentUid &&
                  request.status == FollowRequestStatus.pending) ||
              (request.fromUid == currentUid &&
                  request.status == FollowRequestStatus.awaitingConfirmation)) {
            requests.add(request);
          }
        }
      }

      followRequests.value = requests;
      return requests;
    } catch (e) {
      print('ERROR getting follow requests: $e');
      errorMessage.value = 'Failed to load follow requests: $e';
      return [];
    }
  }

  /// Accept a follow request (called by receiver)
  Future<bool> acceptFollowRequest(String requestId) async {
    try {
      // Get the request details first
      final requestRef = firebaseDatabase.ref('followRequests/$requestId');
      final requestSnapshot = await requestRef.get();

      if (!requestSnapshot.exists) {
        throw Exception('Request not found');
      }

      final requestData = requestSnapshot.value as Map<dynamic, dynamic>;
      final fromUid = requestData['fromUid'] as String;
      final toUid = requestData['toUid'] as String;

      // ESTABLISH MUTUAL FOLLOW immediately when accepting
      // Get current from user's followers list
      final fromUserRef = firebaseDatabase.ref('users/$fromUid');
      final fromSnapshot = await fromUserRef.get();

      List<String> fromFollowers = [];
      if (fromSnapshot.exists) {
        final fromData = fromSnapshot.value as Map<dynamic, dynamic>;
        if (fromData['followers'] != null && fromData['followers'] is List) {
          fromFollowers = List<String>.from(fromData['followers'] as List);
        }
      }

      // Get current to user's following list
      final toUserRef = firebaseDatabase.ref('users/$toUid');
      final toSnapshot = await toUserRef.get();

      List<String> toFollowing = [];
      if (toSnapshot.exists) {
        final toData = toSnapshot.value as Map<dynamic, dynamic>;
        if (toData['following'] != null && toData['following'] is List) {
          toFollowing = List<String>.from(toData['following'] as List);
        }
      }

      // Add to follower/following if not already present
      if (!fromFollowers.contains(toUid)) {
        fromFollowers.add(toUid);
      }
      if (!toFollowing.contains(fromUid)) {
        toFollowing.add(fromUid);
      }

      // Update both users
      await fromUserRef.update({'followers': fromFollowers});
      await toUserRef.update({'following': toFollowing});

      // Now remove the request since mutual follow is established
      await requestRef.remove();

      print('DEBUG: Follow request accepted and mutual follow established');
      await getFollowRequests(); // Refresh list
      await refreshUserData(); // Refresh current user data
      return true;
    } catch (e) {
      print('ERROR accepting follow request: $e');
      errorMessage.value = 'Failed to accept follow request: $e';
      return false;
    }
  }

  /// Reject a follow request
  Future<bool> rejectFollowRequest(String requestId) async {
    try {
      final requestRef = firebaseDatabase.ref('followRequests/$requestId');
      await requestRef.remove();

      print('DEBUG: Follow request rejected and removed');
      await getFollowRequests(); // Refresh list
      return true;
    } catch (e) {
      print('ERROR rejecting follow request: $e');
      errorMessage.value = 'Failed to reject follow request: $e';
      return false;
    }
  }

  /// Confirm follow (called by original sender after receiver accepts)
  Future<bool> confirmFollow(
    String requestId,
    String fromUid,
    String toUid,
  ) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      // Update both users' followers/following lists
      final fromUserRef = firebaseDatabase.ref('users/$fromUid');
      final toUserRef = firebaseDatabase.ref('users/$toUid');

      // Get current followers/following
      final fromSnapshot = await fromUserRef.get();
      final toSnapshot = await toUserRef.get();

      if (fromSnapshot.exists && toSnapshot.exists) {
        final fromData = fromSnapshot.value as Map<dynamic, dynamic>;
        final toData = toSnapshot.value as Map<dynamic, dynamic>;

        List<String> fromFollowing = [];
        if (fromData['following'] != null && fromData['following'] is List) {
          fromFollowing = List<String>.from(fromData['following'] as List);
        }

        List<String> toFollowers = [];
        if (toData['followers'] != null && toData['followers'] is List) {
          toFollowers = List<String>.from(toData['followers'] as List);
        }

        // Add to lists
        if (!fromFollowing.contains(toUid)) {
          fromFollowing.add(toUid);
        }
        if (!toFollowers.contains(fromUid)) {
          toFollowers.add(fromUid);
        }

        // Update Firebase
        await fromUserRef.update({'following': fromFollowing});
        await toUserRef.update({'followers': toFollowers});

        // Remove the follow request
        final requestRef = firebaseDatabase.ref('followRequests/$requestId');
        await requestRef.remove();

        // Refresh current user data
        await refreshUserData();

        print('DEBUG: Follow confirmed and completed');
        return true;
      }

      return false;
    } catch (e) {
      print('ERROR confirming follow: $e');
      errorMessage.value = 'Failed to confirm follow: $e';
      return false;
    }
  }

  // ==================== CHAT METHODS ====================

  Map<String, dynamic>? _toStringKeyedMap(dynamic value) {
    if (value is! Map) {
      return null;
    }

    return value.map((key, val) => MapEntry(key.toString(), val));
  }

  List<String> _extractStringIds(dynamic value) {
    if (value is List) {
      return value.whereType<String>().toList();
    }

    if (value is Map) {
      final result = <String>[];
      value.forEach((key, val) {
        final normalized = val is bool
            ? val
            : (val is num ? val != 0 : val.toString().toLowerCase() == 'true');
        if (normalized) {
          result.add(key.toString());
        }
      });
      return result;
    }

    return [];
  }

  String? _findUidByUsernameFromUsers(dynamic usersValue, String username) {
    final usersMap = _toStringKeyedMap(usersValue);
    if (usersMap == null) {
      return null;
    }

    for (final entry in usersMap.entries) {
      final userData = _toStringKeyedMap(entry.value);
      if (userData == null) {
        continue;
      }

      if ((userData['username'] ?? '').toString() == username) {
        return entry.key;
      }
    }

    return null;
  }

  /// Send a message to another user
  Future<bool> sendMessage(String receiverUsername, String text) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null || user.value == null) {
        throw Exception('User not authenticated');
      }

      // Find receiver by username
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? receiverUid;

      if (snapshot.exists) {
        receiverUid = _findUidByUsernameFromUsers(
          snapshot.value,
          receiverUsername,
        );
      }

      if (receiverUid == null) {
        throw Exception('User not found');
      }

      // Check if they are following each other
      final currentUserSnapshot = await firebaseDatabase
          .ref('users/$currentUid')
          .get();
      final receiverUserSnapshot = await firebaseDatabase
          .ref('users/$receiverUid')
          .get();

      if (currentUserSnapshot.exists && receiverUserSnapshot.exists) {
        final currentUserData =
            _toStringKeyedMap(currentUserSnapshot.value) ?? <String, dynamic>{};
        final receiverUserData =
            _toStringKeyedMap(receiverUserSnapshot.value) ??
            <String, dynamic>{};

        final currentFollowing = _extractStringIds(
          currentUserData['following'],
        );
        final receiverFollowing = _extractStringIds(
          receiverUserData['following'],
        );

        // Must be mutual followers to chat
        if (!currentFollowing.contains(receiverUid) ||
            !receiverFollowing.contains(currentUid)) {
          throw Exception('You must follow each other to chat');
        }
      }

      // Create chat ID (alphabetically sorted to ensure same ID for both users)
      final chatId = currentUid.compareTo(receiverUid) < 0
          ? '${currentUid}_$receiverUid'
          : '${receiverUid}_$currentUid';

      // Save message
      final messageRef = firebaseDatabase.ref('chats/$chatId/messages').push();
      final message = Message(
        id: messageRef.key!,
        text: text,
        senderUid: currentUid,
        senderUsername: user.value!.username,
        receiverUid: receiverUid,
        receiverUsername: receiverUsername,
        timestamp: DateTime.now().toIso8601String(),
        isRead: false,
      );

      await messageRef.set(message.toJson());

      // Update last message info
      await firebaseDatabase.ref('chats/$chatId').update({
        'lastMessage': text,
        'lastMessageTime': message.timestamp,
        'lastMessageSender': currentUid,
      });

      print('DEBUG: Message sent to $receiverUsername');
      return true;
    } catch (e) {
      print('ERROR sending message: $e');
      errorMessage.value = 'Failed to send message: $e';
      return false;
    }
  }

  /// Get messages for a specific chat
  Future<List<Message>> getMessages(String otherUsername) async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      // Find other user's UID
      final usersRef = firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      String? otherUid;

      if (snapshot.exists) {
        otherUid = _findUidByUsernameFromUsers(snapshot.value, otherUsername);
      }

      if (otherUid == null) {
        throw Exception('User not found');
      }

      // Create chat ID
      final chatId = currentUid.compareTo(otherUid) < 0
          ? '${currentUid}_$otherUid'
          : '${otherUid}_$currentUid';

      // Get messages
      final messagesRef = firebaseDatabase.ref('chats/$chatId/messages');
      final messagesSnapshot = await messagesRef.get();

      List<Message> messages = [];

      if (messagesSnapshot.exists) {
        final data = _toStringKeyedMap(messagesSnapshot.value);
        if (data != null) {
          for (final entry in data.entries) {
            final messageData = _toStringKeyedMap(entry.value);
            if (messageData == null) {
              continue;
            }
            final message = Message.fromJson(entry.key, messageData);
            messages.add(message);
          }
        }
      }

      // Sort by timestamp
      messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      return messages;
    } catch (e) {
      print('ERROR getting messages: $e');
      errorMessage.value = 'Failed to load messages: $e';
      return [];
    }
  }

  /// Get list of chats for chat inbox
  Future<List<Map<String, dynamic>>> getChatList() async {
    try {
      final currentUid = firebaseAuth.currentUser?.uid;
      if (currentUid == null) {
        throw Exception('User not authenticated');
      }

      final chatsRef = firebaseDatabase.ref('chats');
      final snapshot = await chatsRef.get();

      List<Map<String, dynamic>> chatList = [];

      if (snapshot.exists) {
        final data = _toStringKeyedMap(snapshot.value);
        if (data == null) {
          return [];
        }

        for (final entry in data.entries) {
          final chatId = entry.key;

          // Check if current user is part of this chat
          if (chatId.contains(currentUid)) {
            final chatData =
                _toStringKeyedMap(entry.value) ?? <String, dynamic>{};

            // Get other user's UID
            final parts = chatId.split('_');
            final otherUid = parts[0] == currentUid ? parts[1] : parts[0];

            // Get other user's data
            final otherUserSnapshot = await firebaseDatabase
                .ref('users/$otherUid')
                .get();
            if (otherUserSnapshot.exists) {
              final otherUserData =
                  _toStringKeyedMap(otherUserSnapshot.value) ??
                  <String, dynamic>{};
              final photos = otherUserData['photos'];
              String firstPhoto = '';
              if (photos is List &&
                  photos.isNotEmpty &&
                  photos.first is String) {
                firstPhoto = photos.first as String;
              }

              chatList.add({
                'chatId': chatId,
                'username': otherUserData['username'] ?? 'User',
                'photo': firstPhoto,
                'lastMessage': chatData['lastMessage'] ?? '',
                'lastMessageTime': chatData['lastMessageTime'] ?? '',
                'unreadCount': 0, // TODO: Implement unread count
              });
            }
          }
        }
      }

      // Sort by last message time
      chatList.sort((a, b) {
        final aTime = a['lastMessageTime'] as String;
        final bTime = b['lastMessageTime'] as String;
        return bTime.compareTo(aTime);
      });

      return chatList;
    } catch (e) {
      print('ERROR getting chat list: $e');
      errorMessage.value = 'Failed to load chats: $e';
      return [];
    }
  }

  /// Listen to messages in real-time
  void listenToMessages(
    String otherUsername,
    Function(List<Message>) onUpdate,
  ) {
    final currentUid = firebaseAuth.currentUser?.uid;
    if (currentUid == null) return;

    // This is async but we'll handle it in the callback
    _setupMessageListener(currentUid, otherUsername, onUpdate);
  }

  Future<void> _setupMessageListener(
    String currentUid,
    String otherUsername,
    Function(List<Message>) onUpdate,
  ) async {
    // Find other user's UID
    final usersRef = firebaseDatabase.ref('users');
    final snapshot = await usersRef.get();

    String? otherUid;

    if (snapshot.exists) {
      otherUid = _findUidByUsernameFromUsers(snapshot.value, otherUsername);
    }

    if (otherUid == null) return;

    // Create chat ID
    final chatId = currentUid.compareTo(otherUid) < 0
        ? '${currentUid}_$otherUid'
        : '${otherUid}_$currentUid';

    // Listen to messages
    final messagesRef = firebaseDatabase.ref('chats/$chatId/messages');
    messagesRef.onValue.listen((event) {
      if (event.snapshot.exists) {
        final data = _toStringKeyedMap(event.snapshot.value);
        List<Message> messages = [];

        if (data != null) {
          for (final entry in data.entries) {
            final messageData = _toStringKeyedMap(entry.value);
            if (messageData == null) {
              continue;
            }
            final message = Message.fromJson(entry.key, messageData);
            messages.add(message);
          }
        }

        // Sort by timestamp
        messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

        onUpdate(messages);
      } else {
        onUpdate([]);
      }
    });
  }
}
