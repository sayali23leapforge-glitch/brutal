import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';

class RateScreen extends StatefulWidget {
  final Function(int) onTabChange;
  const RateScreen({Key? key, required this.onTabChange}) : super(key: key);

  @override
  State<RateScreen> createState() => _RateScreenState();
}

class _RateScreenState extends State<RateScreen> with WidgetsBindingObserver {
  final controller = Get.find<AppController>();
  Worker? _userWorker;
  int currentProfileIndex = 0;
  int currentPhotoIndex = 0;
  int rating = 5;
  RxList<User> otherUsers = RxList<User>([]);
  bool isLoading = true;
  Set<String> userFollowing = {};
  Map<String, String> usernameToUid = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _userWorker = ever<User?>(controller.user, (loadedUser) {
      if (loadedUser != null) {
        _loadOtherUsers();
      }
    });
    _loadOtherUsers();
    Future.delayed(const Duration(seconds: 2), _refreshFollowingStatus);
  }

  @override
  void dispose() {
    _userWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshFollowingStatus();
    }
  }

  Future<void> _loadOtherUsers() async {
    setState(() => isLoading = true);
    try {
      final currentUid = controller.firebaseAuth.currentUser?.uid;
      final following = controller.user.value?.following ?? [];
      final users = <User>[];
      final uidMap = <String, String>{};

      final usersRef = controller.firebaseDatabase.ref('users');
      final snapshot = await usersRef.get();

      if (snapshot.exists && snapshot.value is Map) {
        final data = snapshot.value as Map;
        final ratedProfileVersions = <String, String>{};
        if (currentUid != null && data[currentUid] is Map) {
          final currentUserData = Map<dynamic, dynamic>.from(data[currentUid] as Map);
          final versionsRaw = currentUserData['ratedProfileVersions'];
          if (versionsRaw is Map) {
            versionsRaw.forEach((key, value) {
              ratedProfileVersions[key.toString()] = value.toString();
            });
          }
        }

        for (final entry in data.entries) {
          try {
            final profileUid = entry.key.toString();
            if (currentUid != null && profileUid == currentUid) {
              continue;
            }

            final Map<dynamic, dynamic> userData;
            if (entry.value is Map) {
              userData = Map<dynamic, dynamic>.from(entry.value as Map);
            } else if (entry.value is String) {
              userData = {
                'username': entry.value,
                'age': 0,
                'gender': 'Other',
                'bio': '',
                'photos': <String>[],
                'isPremium': false,
                'dailyRatingsLeft': 15,
                'birthdate': '2000-01-01',
                'averageRating': 0.0,
                'totalRatings': 0,
              };
            } else {
              continue;
            }

            final emailValue = (userData['email'] ?? '').toString().trim();
            final generatedName = emailValue.contains('@')
                ? emailValue.split('@').first
                : 'User ${profileUid.length > 6 ? profileUid.substring(0, 6) : profileUid}';
            final profileUsername = ((userData['username'] ?? userData['name'] ?? userData['displayName'])
                        ?.toString()
                        .trim() ??
                    generatedName)
                .trim();

            if (profileUsername.isEmpty) {
              continue;
            }

            final profileVersion =
                (userData['updatedAt'] ?? userData['createdAt'] ?? '').toString();
            final ratedVersion = ratedProfileVersions[profileUid];
            if (ratedVersion != null &&
                ratedVersion.isNotEmpty &&
                profileVersion.isNotEmpty &&
                ratedVersion == profileVersion) {
              continue;
            }

            uidMap[profileUsername] = profileUid;

            List<String> photos = [];
            if (userData['photos'] is List) {
              photos = List<String>.from((userData['photos'] as List).map((p) => p.toString()));
            } else if (userData['photoUrls'] is List) {
              photos = List<String>.from((userData['photoUrls'] as List).map((p) => p.toString()));
            } else if (userData['photoUrl'] is String && (userData['photoUrl'] as String).trim().isNotEmpty) {
              photos = [(userData['photoUrl'] as String).trim()];
            }

            users.add(
              User(
                username: profileUsername,
                age: (userData['age'] is int) ? userData['age'] : int.tryParse(userData['age'].toString()) ?? 0,
                gender: (userData['gender'] ?? 'Other').toString(),
                bio: (userData['bio'] ?? '').toString(),
                photos: photos,
                isPremium: userData['isPremium'] == true,
                dailyRatingsLeft: (userData['dailyRatingsLeft'] is int)
                    ? userData['dailyRatingsLeft']
                    : int.tryParse(userData['dailyRatingsLeft'].toString()) ?? 15,
                birthdate: (userData['birthdate'] ?? '2000-01-01').toString(),
                averageRating: userData['averageRating'] != null
                    ? double.tryParse(userData['averageRating'].toString()) ?? 0.0
                    : 0.0,
                totalRatings: (userData['totalRatings'] is int)
                    ? userData['totalRatings']
                    : int.tryParse(userData['totalRatings'].toString()) ?? 0,
              ),
            );
          } catch (e, st) {
            print('Rate screen parse skip for ${entry.key}: $e');
            print('Rate screen parse stack: $st');
          }
        }
      }

      if (users.isEmpty && controller.user.value != null) {
        final currentUser = controller.user.value!;
        users.add(currentUser);
        if (currentUid != null) {
          uidMap[currentUser.username] = currentUid;
        }
      }

      setState(() {
        otherUsers.value = users;
        userFollowing = Set<String>.from(following);
        usernameToUid = uidMap;
        currentProfileIndex = 0;
        currentPhotoIndex = 0;
        isLoading = false;
      });
    } catch (e, st) {
      print('Error loading users: $e');
      print('Error loading users stack: $st');
      setState(() {
        otherUsers.value = [];
        isLoading = false;
      });
    }
  }

  bool _isFollowing(String username) {
    final uid = usernameToUid[username];
    if (uid == null) return false;
    return userFollowing.contains(uid);
  }

  Future<void> _refreshFollowingStatus() async {
    try {
      final currentUser = controller.user.value;
      if (currentUser == null) return;
      final following = currentUser.following;
      if (mounted) {
        setState(() {
          userFollowing = Set<String>.from(following);
        });
      }
    } catch (e) {
      print('Error refreshing following status: $e');
    }
  }

  User? get currentProfile =>
      otherUsers.isNotEmpty && currentProfileIndex < otherUsers.length
          ? otherUsers[currentProfileIndex]
          : null;

  ImageProvider _getImageProvider(String photoUrl) {
    if (photoUrl.startsWith('http')) {
      return NetworkImage(photoUrl);
    }
    return AssetImage(photoUrl);
  }

  void _showPricingPlans() {
    print('DEBUG: _showPricingPlans called!');
    showDialog(
      context: context,
      builder: (context) {
        print('DEBUG: Building pricing dialog');
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: AppColors.white,
          title: Text(
            'Choose Your Plan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Free Plan
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray300),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Free',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '₹0',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            Text(
                              '/month',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildFeature('15 ratings per day'),
                        _buildFeature('See only total ratings on score page'),
                        _buildFeature('Basic profile'),
                        _buildFeature('Standard support'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Premium Plan
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Premium',
                              style: Theme.of(context).textTheme.titleLarge!
                                  .copyWith(color: AppColors.white),
                            ),
                            const Icon(
                              Icons.star,
                              color: Color(0xFFFFD700),
                              size: 24,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Text(
                              '₹299',
                              style: Theme.of(context).textTheme.headlineSmall!
                                  .copyWith(color: AppColors.white),
                            ),
                            Text(
                              '/month',
                              style: Theme.of(context).textTheme.bodyMedium!
                                  .copyWith(color: AppColors.white),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildFeaturePremium('Unlimited ratings'),
                        _buildFeaturePremium('See who rated you'),
                        _buildFeaturePremium('Advanced profile'),
                        _buildFeaturePremium('Priority support'),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.white,
                              foregroundColor: AppColors.black,
                            ),
                            onPressed: () async {
                              final success = await controller.updateSubscriptionPlan(isPremium: true);
                              if (!mounted) return;
                              if (success) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Premium ₹299 plan activated')),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(controller.errorMessage.value)),
                                );
                              }
                            },
                            child: const Text('Choose ₹299 Plan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFeature(String feature) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.check, size: 18, color: AppColors.black),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feature,
              style: const TextStyle(color: AppColors.gray700),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturePremium(String feature) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.check, size: 18, color: Color(0xFFFFD700)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feature,
              style: const TextStyle(color: AppColors.white),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon() {
    final hasNotifications = controller.followRequests.isNotEmpty;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              controller.showNotificationModal(context);
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.gray100,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(8),
              child: const Icon(Icons.notifications, size: 24),
            ),
          ),
        ),
        if (hasNotifications)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Center(
                child: Text(
                  controller.followRequests.length.toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = controller.user.value;
      if (user == null) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Spacer(),
                      _buildNotificationIcon(),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.person_add_outlined,
                          size: 64,
                          color: AppColors.gray400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Create Your Profile First',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Complete your profile to rate people',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.gray600),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            controller.currentScreen.value = 'createProfile';
                          },
                          child: const Text('Create Profile'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      // Check if daily ratings limit reached
      if (!user.isPremium && user.dailyRatingsLeft <= 0) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Spacer(),
                      _buildNotificationIcon(),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.lock_outlined, size: 64, color: AppColors.gray400),
                        const SizedBox(height: 16),
                        Text(
                          'Daily Limit Reached',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You have used all 15 daily ratings. View plans to unlock unlimited ratings, or come back after 24 hours to rate new profiles.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.gray600),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _showPricingPlans,
                                child: const Text('View Plans'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  await controller.refreshUserData();
                                  await _loadOtherUsers();
                                },
                                child: const Text('Come Back in 24h'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      // Check if there are any users to rate
      if (isLoading) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Spacer(),
                      _buildNotificationIcon(),
                    ],
                  ),
                ),
                const Expanded(child: Center(child: CircularProgressIndicator())),
              ],
            ),
          ),
        );
      }

      if (otherUsers.isEmpty) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Spacer(),
                      _buildNotificationIcon(),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline,
                          size: 64,
                          color: AppColors.gray400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'All Profiles Rated!',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Great job! You have rated all available profiles.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.gray600),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _loadOtherUsers,
                          child: const Text('Check for New Profiles'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      if (currentProfileIndex >= otherUsers.length || currentProfile == null) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Spacer(),
                      _buildNotificationIcon(),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.done_all, size: 64, color: AppColors.gray400),
                        const SizedBox(height: 16),
                        Text(
                          'All Profiles Rated!',
                          style: Theme.of(context).textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Great job! You have rated all available profiles.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.gray600),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                currentProfileIndex = 0;
                                currentPhotoIndex = 0;
                                rating = 5;
                              });
                              _loadOtherUsers();
                            },
                            child: const Text('Rate Again'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Rate',
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      if (!user.isPremium)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.gray100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${user.dailyRatingsLeft} left',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () {
                                controller.showNotificationModal(context);
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.gray100,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(8),
                                child: const Icon(Icons.notifications, size: 24),
                              ),
                            ),
                          ),
                          if (controller.followRequests.isNotEmpty)
                            Positioned(
                              right: 0,
                              top: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 18,
                                  minHeight: 18,
                                ),
                                child: Center(
                                  child: Text(
                                    controller.followRequests.length.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Profile Card
                Container(
                  height: 400,
                  decoration: BoxDecoration(
                    color: AppColors.gray200,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Photo
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          image: currentProfile!.photos.isNotEmpty
                              ? DecorationImage(
                                  image: _getImageProvider(
                                    currentProfile!.photos[currentPhotoIndex],
                                  ),
                                  fit: BoxFit.cover,
                                )
                              : null,
                          color: AppColors.gray300,
                        ),
                      ),

                      // Gradient overlay
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.5),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),

                      // Photo navigation with swipe gesture
                      if (currentProfile!.photos.length > 1) ...[
                        Positioned(
                          top: 16,
                          left: 16,
                          right: 16,
                          child: Row(
                            children: List.generate(
                              currentProfile!.photos.length,
                              (index) => Expanded(
                                child: Container(
                                  height: 2,
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    color: index == currentPhotoIndex
                                        ? AppColors.white
                                        : Colors.white.withValues(alpha: 0.3),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],

                      // Swipe detector for photos
                      Positioned.fill(
                        child: GestureDetector(
                          onHorizontalDragEnd: (DragEndDetails details) {
                            // Swipe right to previous photo
                            if (details.primaryVelocity! > 0) {
                              if (currentPhotoIndex > 0) {
                                setState(() => currentPhotoIndex--);
                              }
                            }
                            // Swipe left to next photo
                            else if (details.primaryVelocity! < 0) {
                              if (currentPhotoIndex <
                                  currentProfile!.photos.length - 1) {
                                setState(() => currentPhotoIndex++);
                              }
                            }
                          },
                          child: Container(color: Colors.transparent),
                        ),
                      ),

                      // Profile Info
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${currentProfile!.username}, ${currentProfile!.age}',
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (currentProfile!.bio != null &&
                                  currentProfile!.bio!.isNotEmpty)
                                Text(
                                  currentProfile!.bio!,
                                  style: const TextStyle(
                                    color: Color(0xFFE5E5E5),
                                    fontSize: 12,
                                  ),
                                ),
                              if (currentProfile!.totalRatings > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        color: Color(0xFFFFD700),
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${currentProfile!.averageRating.toStringAsFixed(1)} (${currentProfile!.totalRatings})',
                                        style: const TextStyle(
                                          color: Color(0xFFE5E5E5),
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isFollowing(currentProfile!.username) 
                          ? null 
                          : () async {
                          final result = await controller.toggleFollow(currentProfile!.username);
                          if (result && mounted) {
                            // Refresh to update the button
                            await _refreshFollowingStatus();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Now following ${currentProfile!.username}',
                                ),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          } else if (!result && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(controller.errorMessage.value),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowing(currentProfile!.username)
                            ? AppColors.gray200
                            : AppColors.white,
                          foregroundColor: AppColors.black,
                          side: BorderSide(
                            color: _isFollowing(currentProfile!.username)
                              ? AppColors.gray300
                              : AppColors.black,
                            width: 2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _isFollowing(currentProfile!.username) ? Icons.check : Icons.person_add,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isFollowing(currentProfile!.username)
                                ? 'Following'
                                : 'Follow',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isFollowing(currentProfile!.username)
                          ? () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Message ${currentProfile!.username}')),
                            );
                          }
                          : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowing(currentProfile!.username)
                            ? AppColors.black
                            : AppColors.gray100,
                          foregroundColor: _isFollowing(currentProfile!.username)
                            ? AppColors.white
                            : AppColors.gray400,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.message, size: 18),
                            const SizedBox(width: 8),
                            Text('Message'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Rating Slider
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Your Rating',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          '$rating.0',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Slider(
                      value: rating.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      onChanged: (value) =>
                          setState(() => rating = value.toInt()),
                      activeColor: AppColors.black,
                      inactiveColor: AppColors.gray200,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Submit Rating
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (currentProfile == null) return;
                      final ratedUsername = currentProfile!.username;

                      // Submit rating
                      final success = await controller.submitRating(
                        ratedUsername,
                        rating,
                      );

                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Rated $ratedUsername $rating/10',
                            ),
                          ),
                        );

                        // Remove rated profile and show next available profile
                        setState(() {
                          otherUsers.removeWhere((user) => user.username == ratedUsername);
                          if (currentProfileIndex >= otherUsers.length) {
                            currentProfileIndex = 0;
                          }
                          currentPhotoIndex = 0;
                          rating = 5;
                        });

                        if (otherUsers.isEmpty) {
                          await _loadOtherUsers();
                        }
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Failed to submit rating'),
                          ),
                        );
                      }
                    },
                    child: const Text('Submit Rating'),
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      );
    });
  }
}
