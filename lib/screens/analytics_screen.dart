
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../database/database_helper.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const navy = Color(0xFF03244D);
  static const orange = Color(0xFFDD550C);

  int selectedMonths = 6;
  bool isLoading = true;
  String? errorMessage;

  Map<String, int> summary = {};
  Map<String, int> distribution = {};
  Map<String, int> monthlyActivity = {};

  int requestVersion = 0;

  @override
  void initState() {
    super.initState();
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    final version = ++requestVersion;
    final months = selectedMonths;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final results = await Future.wait([
        DatabaseHelper.getAnalyticsSummary(),
        DatabaseHelper.getEquipmentDistribution(),
        DatabaseHelper.getMonthlyCheckouts(months),
      ]);

      if (!mounted || version != requestVersion) return;

      setState(() {
        summary = results[0];
        distribution = results[1];
        monthlyActivity = results[2];
        isLoading = false;
      });
    } catch (error) {
      if (!mounted || version != requestVersion) return;

      setState(() {
        errorMessage = 'Unable to load analytics data.';
        isLoading = false;
      });
    }
  }

  void changePeriod(int months) {
    if (selectedMonths == months) return;

    setState(() {
      selectedMonths = months;
    });

    loadAnalytics();
  }

  Widget buildStatCard(
      String title,
      int value,
      IconData icon,
      Color color,
      ) {
    return Card(
      elevation: 2,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildSummary() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 750 ? 4 : 2;
        final width =
            (constraints.maxWidth - (columns - 1) * 12) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: buildStatCard(
                'Total Equipment',
                summary['total'] ?? 0,
                Icons.devices,
                navy,
              ),
            ),
            SizedBox(
              width: width,
              child: buildStatCard(
                'Available Equipment',
                summary['available'] ?? 0,
                Icons.check_circle_outline,
                Colors.green.shade700,
              ),
            ),
            SizedBox(
              width: width,
              child: buildStatCard(
                'Active Checkouts',
                summary['active'] ?? 0,
                Icons.assignment_outlined,
                orange,
              ),
            ),
            SizedBox(
              width: width,
              child: buildStatCard(
                'Overdue Checkouts',
                summary['overdue'] ?? 0,
                Icons.warning_amber_rounded,
                Colors.red.shade700,
              ),
            ),
          ],
        );
      },
    );
  }

  String formatMonth(String month) {
    const names = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'May', 'Jun', 'Jul', 'Aug',
      'Sep', 'Oct', 'Nov', 'Dec',
    ];

    final parts = month.split('-');
    final index = int.parse(parts[1]) - 1;
    final year = parts[0].substring(2);

    return '${names[index]}\n$year';
  }

  Widget buildBarChart({
    required Map<String, int> data,
    required Color color,
    required bool monthly,
  }) {
    final entries = data.entries.toList();

    final largest = data.values.fold<int>(
      0,
          (largest, value) => value > largest ? value : largest,
    );

    final interval = largest <= 5
        ? 1.0
        : (largest / 5).ceilToDouble();

    final maxY = interval * 5;
    final chartWidth = entries.length * (monthly ? 55.0 : 65.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = chartWidth > constraints.maxWidth
            ? chartWidth
            : constraints.maxWidth;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            height: 240,
            child: BarChart(
              BarChartData(
                minY: 0,
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: const TextStyle(fontSize: 11),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();

                        if (index < 0 || index >= entries.length) {
                          return const SizedBox.shrink();
                        }

                        final label = monthly
                            ? formatMonth(entries[index].key)
                            : entries[index].key;

                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: List.generate(
                  entries.length,
                      (index) {
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: entries[index].value.toDouble(),
                          color: color,
                          width: monthly ? 20 : 30,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildChartCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Card(
      color: Colors.white,
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget buildDistributionChart() {
    final isEmpty = distribution.values.every(
          (value) => value == 0,
    );

    return buildChartCard(
      title: 'Equipment Distribution',
      subtitle: 'Number of equipment items in each category',
      child: isEmpty
          ? const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No equipment has been added yet.'),
        ),
      )
          : buildBarChart(
        data: distribution,
        color: navy,
        monthly: false,
      ),
    );
  }

  Widget buildActivityChart() {
    final isEmpty = monthlyActivity.values.every(
          (value) => value == 0,
    );

    return buildChartCard(
      title: 'Monthly Checkout Activity',
      subtitle: 'Includes active and returned checkouts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reporting Period',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [3, 6, 12].map((months) {
              return ChoiceChip(
                label: Text('$months months'),
                selected: selectedMonths == months,
                onSelected: (_) => changePeriod(months),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          if (isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'No checkouts during this reporting period.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
          buildBarChart(
            data: monthlyActivity,
            color: orange,
            monthly: true,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 40,
              color: Colors.red,
            ),
            const SizedBox(height: 12),
            Text(errorMessage!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: loadAnalytics,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    return ColoredBox(
      color: const Color(0xFFF5F6F8),
      child: RefreshIndicator(
        onRefresh: loadAnalytics,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: navy,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Equipment Analytics',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Inventory and checkout overview',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            buildSummary(),
            const SizedBox(height: 20),
            buildDistributionChart(),
            const SizedBox(height: 20),
            buildActivityChart(),
            const SizedBox(height: 16),
            const Text(
              'Overdue checkouts are included in active checkouts. '
                  'Reporting periods include the current calendar month.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: loadAnalytics,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
