import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../providers/admin_controller.dart';
import '../widgets/admin_layout.dart';

class DebugScreen extends StatefulWidget {
  const DebugScreen({Key? key}) : super(key: key);

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

class _DebugScreenState extends State<DebugScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final controller = Get.find<AdminController>();
      controller.loadAllUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return AdminLayout(
      currentPage: 'debug',
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Debug: User Age Analysis',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            Obx(() {
              final users = controller.users;
              if (users.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              // Group users by age
              final ageGroups = <String, List>{
                '13-17': [],
                '18-24': [],
                '25-34': [],
                '35-44': [],
                '45-54': [],
                '55+': [],
              };

              for (var user in users) {
                int age = user.age;
                String ageGroup;

                if (age < 18) {
                  ageGroup = '13-17';
                } else if (age < 25) {
                  ageGroup = '18-24';
                } else if (age < 35) {
                  ageGroup = '25-34';
                } else if (age < 45) {
                  ageGroup = '35-44';
                } else if (age < 55) {
                  ageGroup = '45-54';
                } else {
                  ageGroup = '55+';
                }

                ageGroups[ageGroup]!.add(user);
              }

              return ListView(
                shrinkWrap: true,
                children: ageGroups.entries.map((entry) {
                  final group = entry.key;
                  final groupUsers = entry.value;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Age Group: $group (${groupUsers.length} users)',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (groupUsers.isEmpty)
                            const Text('No users in this group')
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var user in groupUsers)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Colors.grey.shade300,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Username: ${user.username}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Text('Age: ${user.age}'),
                                          Text('Email: ${user.email}'),
                                          Text('Gender: ${user.gender}'),
                                          Text('Status: ${user.status}'),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
          ],
        ),
      ),
    );
  }
}
