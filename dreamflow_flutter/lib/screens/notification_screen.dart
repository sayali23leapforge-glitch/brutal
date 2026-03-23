import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../models/follow_request.dart';
import '../theme/app_theme.dart';

class NotificationScreen extends StatefulWidget {
  final VoidCallback onClose;
  const NotificationScreen({Key? key, required this.onClose}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final controller = Get.find<AppController>();

  @override
  void initState() {
    super.initState();
    _loadFollowRequests();
  }

  Future<void> _loadFollowRequests() async {
    await controller.getFollowRequests();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pendingRequests = controller.followRequests
          .where((r) => r.status == FollowRequestStatus.pending && 
                       r.toUid == controller.firebaseAuth.currentUser?.uid)
          .toList();
      
      final awaitingConfirmation = controller.followRequests
          .where((r) => r.status == FollowRequestStatus.awaitingConfirmation && 
                       r.fromUid == controller.firebaseAuth.currentUser?.uid)
          .toList();

      return Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: AppColors.white,
          title: Text('Notifications', style: Theme.of(context).textTheme.displaySmall),
          actions: [
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.black, size: 24),
              onPressed: widget.onClose,
            ),
          ],
        ),
        body: (pendingRequests.isEmpty && awaitingConfirmation.isEmpty)
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle, size: 64, color: AppColors.gray300),
                    const SizedBox(height: 16),
                    Text('All Caught Up!',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 8),
                    const Text('No pending notifications'),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  // Pending follow requests (received)
                  if (pendingRequests.isNotEmpty) ...[
                    Text('Follow Requests', 
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    ...pendingRequests.map((req) => _buildFollowRequestCard(context, req)),
                    const SizedBox(height: 24),
                  ],
                  
                  // Awaiting confirmation (sent by you, accepted by them)
                  if (awaitingConfirmation.isNotEmpty) ...[
                    Text('Awaiting Your Confirmation', 
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    ...awaitingConfirmation.map((req) => _buildConfirmationCard(context, req)),
                  ],
                ],
              ),
      );
    });
  }

  Widget _buildFollowRequestCard(BuildContext context, FollowRequest req) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.gray300,
                  shape: BoxShape.circle,
                  image: req.photo.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(req.photo),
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
                    Text(req.fromUsername,
                        style: Theme.of(context).textTheme.bodyLarge),
                    Text('${req.age} years old',
                        style: Theme.of(context).textTheme.bodySmall),
                    Text('wants to follow you',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.gray600,
                        )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await controller.acceptFollowRequest(req.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Accepted! ${req.fromUsername} will be notified.')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.black,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check, size: 18, color: AppColors.white),
                        SizedBox(width: 8),
                        Text('Accept', style: TextStyle(color: AppColors.white)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GestureDetector(
                  onTap: () async {
                    await controller.rejectFollowRequest(req.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Follow request rejected')),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray200, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.close, size: 18),
                        SizedBox(width: 8),
                        Text('Reject'),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationCard(BuildContext context, FollowRequest req) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.gray300,
                  shape: BoxShape.circle,
                  image: req.photo.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(req.photo),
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
                    Text(req.toUsername,
                        style: Theme.of(context).textTheme.bodyLarge),
                    Text('accepted your follow request!',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.green.shade700,
                        )),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                await controller.confirmFollow(req.id, req.fromUid, req.toUid);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('You are now following ${req.toUsername}!')),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text('Confirm & Follow', 
                  style: TextStyle(color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
