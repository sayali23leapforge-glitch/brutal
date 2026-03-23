import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../providers/admin_controller.dart';

class AdminLayout extends StatelessWidget {
  final String currentPage;
  final Widget child;

  const AdminLayout({
    Key? key,
    required this.currentPage,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          NavigationRail(
            selectedIndex: _getPageIndex(currentPage),
            onDestinationSelected: (index) {
              _navigateToPage(index);
            },
            labelType: NavigationRailLabelType.selected,
            destinations: const [
              NavigationRailDestination(
                icon: Icon(Icons.dashboard),
                selectedIcon: Icon(Icons.dashboard),
                label: Text('Dashboard'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.people),
                selectedIcon: Icon(Icons.people),
                label: Text('Users'),
              ),
              NavigationRailDestination(
                icon: Icon(Icons.warning),
                selectedIcon: Icon(Icons.warning),
                label: Text('Reports'),
              ),
            ],
          ),
          // Main Content
          Expanded(
            child: Column(
              children: [
                // Top Bar
                Material(
                  elevation: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    color: Colors.black,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Dream Flow Admin',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Obx(() => Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.grey.shade700,
                              child: Text(
                                controller.adminEmail.value.isNotEmpty
                                    ? controller.adminEmail.value[0].toUpperCase()
                                    : 'A',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  controller.adminEmail.value,
                                  style: TextStyle(
                                    color: Colors.grey.shade300,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 24),
                            ElevatedButton.icon(
                              onPressed: () {
                                controller.logout();
                                Get.offNamed('/login');
                              },
                              icon: const Icon(Icons.logout),
                              label: const Text('Logout'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red.shade700,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        )),
                      ],
                    ),
                  ),
                ),
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _getPageIndex(String page) {
    switch (page) {
      case 'dashboard':
        return 0;
      case 'users':
        return 1;
      case 'reports':
        return 2;
      default:
        return 0;
    }
  }

  void _navigateToPage(int index) {
    switch (index) {
      case 0:
        Get.offNamed('/dashboard');
        break;
      case 1:
        Get.offNamed('/users');
        break;
      case 2:
        Get.offNamed('/reports');
        break;
    }
  }
}
