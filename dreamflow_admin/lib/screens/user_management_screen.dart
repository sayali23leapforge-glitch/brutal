import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../providers/admin_controller.dart';
import '../widgets/admin_layout.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({Key? key}) : super(key: key);

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  @override
  void initState() {
    super.initState();
    print('=== UserManagementScreen initState ===');
    Future.microtask(() {
      final controller = Get.find<AdminController>();
      print('Controller found: $controller');
      print('Users count before load: ${controller.users.length}');
      controller.loadAllUsers();
      print('loadAllUsers() called');
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return AdminLayout(
      currentPage: 'users',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'User Management',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Obx(() {
              final userCount = controller.users.length;
              final isLoading = controller.isLoading.value;
              print('=== Build Obx ===');
              print('Users count: $userCount');
              print('IsLoading: $isLoading');
              
              if (isLoading) {
                print('Showing loading indicator');
                return const Center(child: CircularProgressIndicator());
              }

              if (userCount == 0) {
                print('No users - showing empty message');
                return const Center(child: Text('No users found'));
              }

              print('Rendering $userCount users');
              return Column(
                children: List.generate(
                  userCount,
                  (index) => _buildSimpleUserCard(
                    controller.users[index],
                    controller,
                    context,
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSimpleUserCard(
    dynamic user,
    AdminController controller,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Header
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.black,
                child: Text(
                  (user.username?.isNotEmpty ?? false)
                      ? user.username![0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.username ?? 'Unknown',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      user.email ?? 'Phone User',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton(
                itemBuilder: (context) => [
                  PopupMenuItem(
                    child: const Text('View Ratings'),
                    onTap: () {
                      controller.loadUserRatings(user.username);
                      _showRatingsDialog(context, user.username);
                    },
                  ),
                  PopupMenuItem(
                    child: const Text('Lock/Unlock'),
                    onTap: () {
                      _showConfirmDialog(
                        context,
                        'Lock user?',
                        () {},
                      );
                    },
                  ),
                  PopupMenuItem(
                    child: const Text('Ban'),
                    onTap: () {
                      _showConfirmDialog(context, 'Ban user?', () {});
                    },
                  ),
                  PopupMenuItem(
                    child: const Text('Delete'),
                    onTap: () {
                      _showConfirmDialog(context, 'Delete user?', () {});
                    },
                  ),
                ],
                child: const Icon(Icons.more_vert),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Status Chips
          Wrap(
            spacing: 8,
            children: [
              Chip(
                label: Text(
                  user.plan ?? 'Free',
                  style: const TextStyle(fontSize: 11),
                ),
                backgroundColor: (user.plan == 'premium')
                    ? Colors.amber.shade100
                    : Colors.grey.shade100,
              ),
              Chip(
                label: Text(
                  user.status ?? 'active',
                  style: const TextStyle(fontSize: 11),
                ),
                backgroundColor: _getStatusColor(user.status ?? 'active'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Stats Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatColumn('Rating', '${(user.averageRating ?? 0).toStringAsFixed(1)}/5'),
              _buildStatColumn('Ratings', '${user.totalRatings ?? 0}'),
              _buildStatColumn('Followers', '${user.followers?.length ?? 0}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return Colors.green.shade100;
      case 'locked':
        return Colors.orange.shade100;
      case 'banned':
        return Colors.red.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  void _showConfirmDialog(
    BuildContext context,
    String title,
    VoidCallback onConfirm,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              onConfirm();
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showRatingsDialog(BuildContext context, String username) {
    final controller = Get.find<AdminController>();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ratings for $username',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Obx(() {
                  if (controller.currentUserRatings.isEmpty) {
                    return const Center(child: Text('No ratings'));
                  }

                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView(
                      shrinkWrap: true,
                      children: controller.currentUserRatings.map((rating) {
                        return Card(
                          child: ListTile(
                            title: Text('Rating: ${rating.rating}/5'),
                            subtitle: Text(
                              'From: ${rating.fromUsername ?? rating.fromUid}',
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
