import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';

class FollowersScreen extends StatefulWidget {
  final String type; // 'followers' or 'following'
  final VoidCallback onClose;
  const FollowersScreen({Key? key, required this.type, required this.onClose})
      : super(key: key);

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  final controller = Get.find<AppController>();
  List<Map<String, dynamic>> users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => isLoading = true);
    
    final currentUser = controller.user.value;
    if (currentUser == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final List<String> userIds = widget.type == 'followers' 
          ? currentUser.followers 
          : currentUser.following;

      List<Map<String, dynamic>> loadedUsers = [];

      for (String uid in userIds) {
        final userSnapshot = await controller.firebaseDatabase.ref('users/$uid').get();
        if (userSnapshot.exists) {
          final userData = userSnapshot.value as Map<dynamic, dynamic>;
          loadedUsers.add({
            'uid': uid,
            'username': userData['username'] ?? 'User',
            'photo': (userData['photos'] != null && 
                     userData['photos'] is List && 
                     (userData['photos'] as List).isNotEmpty)
                ? userData['photos'][0]
                : '',
          });
        }
      }

      setState(() {
        users = loadedUsers;
        isLoading = false;
      });
    } catch (e) {
      print('ERROR loading users: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _unfollowUser(String uid, String username) async {
    try {
      final currentUid = controller.firebaseAuth.currentUser?.uid;
      if (currentUid == null) return;

      // Remove from current user's following list
      final currentUserRef = controller.firebaseDatabase.ref('users/$currentUid');
      final snapshot = await currentUserRef.get();
      
      if (snapshot.exists) {
        final userData = snapshot.value as Map<dynamic, dynamic>;
        List<String> following = [];
        if (userData['following'] != null && userData['following'] is List) {
          following = List<String>.from(userData['following'] as List);
        }
        following.remove(uid);
        await currentUserRef.update({'following': following});

        // Remove from other user's followers list
        final otherUserRef = controller.firebaseDatabase.ref('users/$uid');
        final otherSnapshot = await otherUserRef.get();
        
        if (otherSnapshot.exists) {
          final otherData = otherSnapshot.value as Map<dynamic, dynamic>;
          List<String> followers = [];
          if (otherData['followers'] != null && otherData['followers'] is List) {
            followers = List<String>.from(otherData['followers'] as List);
          }
          followers.remove(currentUid);
          await otherUserRef.update({'followers': followers});
        }

        await controller.refreshUserData();
        _loadUsers();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Unfollowed $username')),
          );
        }
      }
    } catch (e) {
      print('ERROR unfollowing user: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to unfollow')),
        );
      }
    }
  }

  Future<void> _removeFollower(String uid, String username) async {
    try {
      final currentUid = controller.firebaseAuth.currentUser?.uid;
      if (currentUid == null) return;

      // Remove from current user's followers list
      final currentUserRef = controller.firebaseDatabase.ref('users/$currentUid');
      final snapshot = await currentUserRef.get();
      
      if (snapshot.exists) {
        final userData = snapshot.value as Map<dynamic, dynamic>;
        List<String> followers = [];
        if (userData['followers'] != null && userData['followers'] is List) {
          followers = List<String>.from(userData['followers'] as List);
        }
        followers.remove(uid);
        await currentUserRef.update({'followers': followers});

        // Remove from other user's following list
        final otherUserRef = controller.firebaseDatabase.ref('users/$uid');
        final otherSnapshot = await otherUserRef.get();
        
        if (otherSnapshot.exists) {
          final otherData = otherSnapshot.value as Map<dynamic, dynamic>;
          List<String> following = [];
          if (otherData['following'] != null && otherData['following'] is List) {
            following = List<String>.from(otherData['following'] as List);
          }
          following.remove(currentUid);
          await otherUserRef.update({'following': following});
        }

        await controller.refreshUserData();
        _loadUsers();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Removed $username from followers')),
          );
        }
      }
    } catch (e) {
      print('ERROR removing follower: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to remove follower')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _buildFollowersContent();
  }

  Widget _buildFollowersContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : users.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, 
                              size: 48, 
                              color: AppColors.gray300),
                          const SizedBox(height: 16),
                          Text(
                            widget.type == 'followers' 
                                ? 'No Followers Yet' 
                                : 'Not Following Anyone',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            widget.type == 'followers'
                                ? 'When people follow you, they will appear here'
                                : 'Start following people to see them here',
                            style: const TextStyle(color: AppColors.gray500),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.gray50,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: AppColors.gray300,
                                  shape: BoxShape.circle,
                                  image: user['photo'].isNotEmpty
                                      ? DecorationImage(
                                          image: NetworkImage(user['photo']),
                                          fit: BoxFit.cover,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  user['username'],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (widget.type == 'following')
                                TextButton(
                                  onPressed: () => _unfollowUser(
                                      user['uid'], user['username']),
                                  style: TextButton.styleFrom(
                                    backgroundColor: AppColors.gray200,
                                  ),
                                  child: const Text('Unfollow',
                                      style: TextStyle(
                                        color: AppColors.black,
                                        fontSize: 12,
                                      )),
                                ),
                              if (widget.type == 'followers')
                                TextButton(
                                  onPressed: () => _removeFollower(
                                      user['uid'], user['username']),
                                  style: TextButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.gray200, width: 2),
                                  ),
                                  child: const Text('Remove',
                                      style: TextStyle(
                                        color: AppColors.black,
                                        fontSize: 12,
                                      )),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: TextButton(
            onPressed: widget.onClose,
            child: const Text('Close'),
          ),
        ),
      ],
    );
  }
}
