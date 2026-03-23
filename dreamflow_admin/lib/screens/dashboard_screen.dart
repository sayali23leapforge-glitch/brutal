import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fl_chart/fl_chart.dart';
import '../providers/admin_controller.dart';
import '../widgets/admin_layout.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Defer data loading to after build phase completes
    Future.microtask(() {
      final controller = Get.find<AdminController>();
      controller.loadDashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminController>();

    return AdminLayout(
      currentPage: 'dashboard',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Stats Cards
            Obx(() {
              final stats = controller.dashboardStats.value;
              if (stats == null) {
                return const Center(child: CircularProgressIndicator());
              }

              return Wrap(
                spacing: 24,
                runSpacing: 24,
                children: [
                  StatCard(
                    title: 'Total Users',
                    value: stats.totalUsers.toString(),
                    icon: Icons.people,
                    color: Colors.blue,
                  ),
                  StatCard(
                    title: 'Active Users',
                    value: stats.activeUsers.toString(),
                    icon: Icons.check_circle,
                    color: Colors.green,
                  ),
                  StatCard(
                    title: 'Premium Users',
                    value: stats.premiumUsers.toString(),
                    icon: Icons.star,
                    color: Colors.amber,
                  ),
                  StatCard(
                    title: 'Total Ratings',
                    value: stats.totalRatings.toString(),
                    icon: Icons.rate_review,
                    color: Colors.purple,
                  ),
                  StatCard(
                    title: 'Total Reports',
                    value: stats.totalReports.toString(),
                    icon: Icons.warning,
                    color: Colors.red,
                  ),
                  StatCard(
                    title: 'Premium Rate',
                    value: stats.totalUsers > 0
                        ? '${((stats.premiumUsers / stats.totalUsers) * 100).toStringAsFixed(1)}%'
                        : '0%',
                    icon: Icons.percent,
                    color: Colors.indigo,
                  ),
                ],
              );
            }),
            const SizedBox(height: 40),
            // Charts
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Gender Distribution',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Obx(() {
                            final stats = controller.dashboardStats.value;
                            if (stats == null) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final data = stats.genderDistribution;
                            if (data.isEmpty) {
                              return const Center(
                                child: Text('No data available'),
                              );
                            }

                            return SizedBox(
                              height: 300,
                              child: PieChart(
                                PieChartData(
                                  sections: _buildGenderSections(data),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Age Distribution',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 24),
                          Obx(() {
                            final stats = controller.dashboardStats.value;
                            if (stats == null) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final data = stats.ageDistribution;
                            if (data.isEmpty) {
                              return const Center(
                                child: Text('No data available'),
                              );
                            }

                            return SizedBox(
                              height: 300,
                              child: BarChart(
                                BarChartData(
                                  barGroups: _buildAgeBarGroups(data),
                                  borderData: FlBorderData(show: false),
                                  gridData: FlGridData(show: true),
                                  titlesData: FlTitlesData(
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        getTitlesWidget: (value, meta) {
                                          final ageGroupOrder = ['13-17', '18-24', '25-34', '35-44', '45-54', '55+'];
                                          final sortedAgeGroups = ageGroupOrder.where((group) => data.containsKey(group)).toList();
                                          if (value.toInt() < sortedAgeGroups.length) {
                                            return Text(
                                              sortedAgeGroups[value.toInt()],
                                              style: const TextStyle(fontSize: 10),
                                            );
                                          }
                                          return const Text('');
                                        },
                                      ),
                                    ),
                                    leftTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 40,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<PieChartSectionData> _buildGenderSections(Map<String, int> data) {
    final total = data.values.fold<int>(0, (sum, val) => sum + val);
    final colors = [Colors.black, Colors.grey.shade600, Colors.grey.shade400];
    int colorIndex = 0;

    return data.entries.map((entry) {
      final percentage = (entry.value / total) * 100;
      final section = PieChartSectionData(
        color: colors[colorIndex % colors.length],
        value: percentage,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 100,
        titleStyle: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      );
      colorIndex++;
      return section;
    }).toList();
  }

  List<BarChartGroupData> _buildAgeBarGroups(Map<String, int> data) {
    final ageGroupOrder = ['13-17', '18-24', '25-34', '35-44', '45-54', '55+'];
    final sortedAgeGroups = ageGroupOrder.where((group) => data.containsKey(group)).toList();
    
    return List.generate(
      sortedAgeGroups.length,
      (index) => BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: data[sortedAgeGroups[index]]!.toDouble(),
            color: Colors.black87,
          ),
        ],
      ),
    );
  }
}
