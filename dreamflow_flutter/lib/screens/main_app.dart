import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/app_controller.dart';
import '../theme/app_theme.dart';
import 'rate_screen.dart';
import 'chat_inbox_screen.dart';
import 'my_score_screen.dart';
import 'settings_screen.dart';

class MainApp extends StatefulWidget {
  const MainApp({Key? key}) : super(key: key);

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final controller = Get.find<AppController>();
  int activeTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = controller.user.value;
      
      if (user == null) {
        return Scaffold(
          backgroundColor: AppColors.white,
          body: const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }

      return Scaffold(
        backgroundColor: AppColors.white,
        body: IndexedStack(
          index: activeTabIndex,
          children: [
            RateScreen(onTabChange: (index) => setState(() => activeTabIndex = index)),
            const ChatInboxScreen(),
            const MyScoreScreen(),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.gray200, width: 1)),
            color: AppColors.white,
          ),
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
          child: Obx(() {
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.favorite_outline, 'Rate', hasNotification: controller.followRequests.isNotEmpty),
                _buildNavItem(1, Icons.message_outlined, 'Chat', hasNotification: controller.hasUnreadChatMessages.value),
                _buildNavItem(2, Icons.trending_up, 'Score'),
                _buildNavItem(3, Icons.settings_outlined, 'Settings'),
              ],
            );
          }),
        ),
      );
    });
  }

  Widget _buildNavItem(int index, IconData icon, String label, {bool hasNotification = false}) {
    final isActive = activeTabIndex == index;
    return GestureDetector(
      onTap: () {
        if (index == 1) {
          controller.markMessagesViewed();
        }
        setState(() => activeTabIndex = index);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: isActive ? AppColors.black : AppColors.gray400),
                const SizedBox(height: 4),
                Text(label,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: isActive ? AppColors.black : AppColors.gray400,
                    )),
              ],
            ),
            if (hasNotification)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
