import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import 'chat_screen.dart';

class ChatInboxScreen extends StatefulWidget {
  const ChatInboxScreen({Key? key}) : super(key: key);

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> with WidgetsBindingObserver {
  final controller = Get.find<AppController>();
  final searchController = TextEditingController();
  List<Map<String, dynamic>> chatList = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadChats();
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh chats when returning to chat screen
      _loadChats();
    }
  }

  Future<void> _loadChats() async {
    setState(() => isLoading = true);
    
    try {
      // Get current user's data
      final currentUser = controller.user.value;
      if (currentUser == null) {
        setState(() => isLoading = false);
        return;
      }

      // Get all users data to check for mutual follows
      final usersRef = controller.firebaseDatabase.ref('users');
      final usersSnapshot = await usersRef.get();
      
      List<Map<String, dynamic>> mutualFollowUsers = [];
      
      if (usersSnapshot.exists) {
        final usersData = usersSnapshot.value as Map<dynamic, dynamic>;
        
        // For each user the current user is following
        for (String followingUid in currentUser.following) {
          // Find the user with this UID
          for (var entry in usersData.entries) {
            if (entry.key == followingUid) {
              final userData = entry.value as Map<dynamic, dynamic>;
              final username = userData['username'] ?? 'User';
              
              // Check if this user follows current user back (mutual follow)
              final followers = userData['followers'] != null && userData['followers'] is List
                ? List<String>.from(userData['followers'] as List)
                : [];
              
              final currentUserUid = controller.firebaseAuth.currentUser?.uid ?? '';
              final hasMutualFollow = followers.contains(currentUserUid);
              
              // Only show in chat if mutual follow exists
              if (hasMutualFollow) {
                mutualFollowUsers.add({
                  'uid': followingUid,
                  'username': username,
                  'photo': (userData['photos'] != null && userData['photos'] is List && (userData['photos'] as List).isNotEmpty) 
                      ? userData['photos'][0] 
                      : '',
                  'lastMessage': 'Start a conversation',
                  'lastMessageTime': '',
                  'unreadCount': 0,
                });
              }
              break;
            }
          }
        }
      }
      
      setState(() {
        chatList = mutualFollowUsers;
        isLoading = false;
      });
    } catch (e) {
      print('ERROR loading chats: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    searchController.dispose();
    super.dispose();
  }

  String _formatTime(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(dateTime);
      
      if (diff.inDays == 0) {
        return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
      } else if (diff.inDays == 1) {
        return 'Yesterday';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}d ago';
      } else {
        return '${dateTime.day}/${dateTime.month}';
      }
    } catch (e) {
      return '';
    }
  }

  Widget _buildNotificationIcon() {
    return Obx(() {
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
    });
  }
  @override
  Widget build(BuildContext context) {
    final filtered = chatList
        .where((chat) => chat['username']
            .toString()
            .toLowerCase()
            .contains(searchController.text.toLowerCase()))
        .toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Messages', style: Theme.of(context).textTheme.displaySmall),
                    _buildNotificationIcon(),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search conversations...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.gray400),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Colors.transparent),
                    ),
                    filled: true,
                    fillColor: AppColors.gray50,
                    contentPadding: const EdgeInsets.all(16),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : chatList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.mail_outline, size: 48, color: AppColors.gray300),
                            const SizedBox(height: 16),
                            Text('No Conversations Yet',
                                style: Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 8),
                            const Text('Follow each other to start chatting'),
                          ],
                        ),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Text('No results found',
                                style: Theme.of(context).textTheme.bodyMedium),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final chat = filtered[index];
                              return GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ChatScreen(
                                        username: chat['username'],
                                        photo: chat['photo'],
                                      ),
                                    ),
                                  );
                                  // Reload chats when returning
                                  _loadChats();
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.gray50,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          color: AppColors.gray300,
                                          shape: BoxShape.circle,
                                          image: chat['photo'].isNotEmpty
                                              ? DecorationImage(
                                                  image: NetworkImage(chat['photo']),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(chat['username'],
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyLarge!
                                                    .copyWith(fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 4),
                                            Text(
                                              chat['lastMessage'] ?? 'No messages yet',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.gray500,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            _formatTime(chat['lastMessageTime'] ?? ''),
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.gray400,
                                            ),
                                          ),
                                          if (chat['unreadCount'] > 0) ...[
                                            const SizedBox(height: 4),
                                            Container(
                                              padding: const EdgeInsets.all(6),
                                              decoration: const BoxDecoration(
                                                color: AppColors.black,
                                                shape: BoxShape.circle,
                                              ),
                                              child: Text(
                                                '${chat['unreadCount']}',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
