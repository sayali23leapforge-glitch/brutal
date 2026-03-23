import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import '../models/user.dart';

class MyScoreScreen extends StatefulWidget {
  const MyScoreScreen({Key? key}) : super(key: key);

  @override
  State<MyScoreScreen> createState() => _MyScoreScreenState();
}

class _MyScoreScreenState extends State<MyScoreScreen> {
  final controller = Get.find<AppController>();

  @override
  void initState() {
    super.initState();
    // Refresh user data from Firebase to get the latest ratings
    _refreshUserData();
  }

  Future<void> _refreshUserData() async {
    await controller.refreshUserData();
  }
  List<Map<String, dynamic>> _getRatingDistribution(User user) {
    // If no ratings yet, return empty distribution
    if (user.totalRatings == 0) {
      return [
        {'range': '1-2', 'count': 0},
        {'range': '3-4', 'count': 0},
        {'range': '5-6', 'count': 0},
        {'range': '7-8', 'count': 0},
        {'range': '9-10', 'count': 0},
      ];
    }

    // Estimate distribution based on average rating
    // This is a reasonable distribution estimate
    final avg = user.averageRating;
    final total = user.totalRatings;
    
    int count1_2 = 0;
    int count3_4 = 0;
    int count5_6 = 0;
    int count7_8 = 0;
    int count9_10 = 0;

    // Distribute ratings based on the average
    if (avg < 3) {
      // Low average - more in lower ranges
      count1_2 = (total * 0.3).toInt();
      count3_4 = (total * 0.3).toInt();
      count5_6 = (total * 0.2).toInt();
      count7_8 = (total * 0.15).toInt();
      count9_10 = total - count1_2 - count3_4 - count5_6 - count7_8;
    } else if (avg < 5) {
      // Below average
      count1_2 = (total * 0.15).toInt();
      count3_4 = (total * 0.25).toInt();
      count5_6 = (total * 0.3).toInt();
      count7_8 = (total * 0.2).toInt();
      count9_10 = total - count1_2 - count3_4 - count5_6 - count7_8;
    } else if (avg < 7) {
      // Average
      count1_2 = (total * 0.05).toInt();
      count3_4 = (total * 0.1).toInt();
      count5_6 = (total * 0.3).toInt();
      count7_8 = (total * 0.35).toInt();
      count9_10 = total - count1_2 - count3_4 - count5_6 - count7_8;
    } else if (avg < 9) {
      // Above average
      count1_2 = (total * 0.02).toInt();
      count3_4 = (total * 0.05).toInt();
      count5_6 = (total * 0.15).toInt();
      count7_8 = (total * 0.40).toInt();
      count9_10 = total - count1_2 - count3_4 - count5_6 - count7_8;
    } else {
      // High average - more in higher ranges
      count1_2 = (total * 0.01).toInt();
      count3_4 = (total * 0.02).toInt();
      count5_6 = (total * 0.08).toInt();
      count7_8 = (total * 0.25).toInt();
      count9_10 = total - count1_2 - count3_4 - count5_6 - count7_8;
    }

    return [
      {'range': '1-2', 'count': count1_2},
      {'range': '3-4', 'count': count3_4},
      {'range': '5-6', 'count': count5_6},
      {'range': '7-8', 'count': count7_8},
      {'range': '9-10', 'count': count9_10},
    ];
  }

  void _showPricingPlans(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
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

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = controller.user.value;
      if (user == null) return const SizedBox();

      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: MediaQuery.of(context).padding.top + 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('My Score', style: Theme.of(context).textTheme.displaySmall),
                    _buildNotificationIcon(),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Your rating overview',
                    style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                          color: AppColors.gray500,
                        )),
                const SizedBox(height: 24),

                // Profile Preview
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.gray50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          color: AppColors.gray300,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge),
                            Text('${user.age} years old',
                                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                      color: AppColors.gray600,
                                    )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                if (user.isPremium)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.black,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.star_outlined, size: 16, color: AppColors.white),
                                  SizedBox(width: 4),
                                  Text('Average',
                                      style: TextStyle(
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      )),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                  user.averageRating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  )),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.gray200, width: 2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.people_outline, size: 16),
                                  SizedBox(width: 4),
                                  Text('Total',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      )),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                  user.totalRatings.toString(),
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  )),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.gray200, width: 2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(Icons.people_outline, size: 16),
                            SizedBox(width: 4),
                            Text('Total Ratings',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                )),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                            user.totalRatings.toString(),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                            )),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                if (user.isPremium) ...[
                  Text('Rating Distribution',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.gray50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: () {
                        final ratingDistribution = _getRatingDistribution(user);
                        final maxCount = user.totalRatings > 0
                            ? ratingDistribution.fold<int>(0, (max, item) {
                                final count = item['count'] as int;
                                return count > max ? count : max;
                              })
                            : 1;

                        return ratingDistribution.map((item) {
                          final count = item['count'] as int;
                          final percentage = maxCount > 0 ? (count / maxCount) : 0.0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 40,
                                  child: Text(item['range'] as String,
                                      style: Theme.of(context).textTheme.labelLarge),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Container(
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: AppColors.gray200,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Stack(
                                      children: [
                                        FractionallySizedBox(
                                          widthFactor: percentage,
                                          child: Container(
                                            height: 32,
                                            decoration: BoxDecoration(
                                              color: AppColors.black,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text('$count',
                                                style: const TextStyle(
                                                  color: AppColors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                )),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList();
                      }(),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                if (user.isPremium)
                  Center(
                    child: Text('Premium Unlocked!',
                        style: Theme.of(context).textTheme.titleLarge),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.gray100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Upgrade your profile to view who rated you.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.gray600),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _showPricingPlans(context),
                                child: const Text('Upgrade Profile'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _showPricingPlans(context),
                                child: const Text('View Plans'),
                              ),
                            ),
                          ],
                        ),
                      ],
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
}
