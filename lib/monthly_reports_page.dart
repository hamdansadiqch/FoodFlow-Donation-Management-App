import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'utils/error_handler.dart';

/// Monthly reports page for admins (US05)
class MonthlyReportsPage extends StatefulWidget {
  const MonthlyReportsPage({super.key});

  @override
  State<MonthlyReportsPage> createState() => _MonthlyReportsPageState();
}

class _MonthlyReportsPageState extends State<MonthlyReportsPage> {
  DateTime _selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final monthEnd = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Reports'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          // Month selector
          Container(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _selectMonth(context),
                  icon: const Icon(Icons.calendar_month),
                  label: Text(
                    DateFormat('MMMM yyyy').format(_selectedMonth),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month - 1,
                      );
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _selectedMonth = DateTime(
                        _selectedMonth.year,
                        _selectedMonth.month + 1,
                      );
                    });
                  },
                ),
              ],
            ),
          ),

          // Report content
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('donations')
                  .where('pickupDate', isGreaterThanOrEqualTo: Timestamp.fromDate(monthStart))
                  .where('pickupDate', isLessThanOrEqualTo: Timestamp.fromDate(monthEnd))
                  .orderBy('pickupDate')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          Text(
                            ErrorHandler.getOperationErrorMessage('load_data', snapshot.error),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final donations = snapshot.data?.docs ?? [];

                if (donations.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.assessment_outlined, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No donations found for this month',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return _buildReportContent(context, donations);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportContent(BuildContext context, List<QueryDocumentSnapshot> donations) {
    // Calculate statistics
    int totalDonations = donations.length;
    double totalWeight = 0;
    Map<String, int> foodCategories = {};
    Map<String, double> foodCategoriesWeight = {};
    Map<String, Map<String, dynamic>> donorStats = {};

    for (var doc in donations) {
      final data = doc.data() as Map<String, dynamic>;
      final weight = data['weightKg'];
      if (weight != null) {
        final weightValue = (weight is int) ? weight.toDouble() : weight;
        totalWeight += weightValue;
      }

      final foodType = data['foodType'] ?? 'Other';
      foodCategories[foodType] = (foodCategories[foodType] ?? 0) + 1;
      if (weight != null) {
        final weightValue = (weight is int) ? weight.toDouble() : weight;
        foodCategoriesWeight[foodType] = (foodCategoriesWeight[foodType] ?? 0.0) + weightValue;
      }

      final orgName = data['organizationName'] ?? 'Unknown';
      if (!donorStats.containsKey(orgName)) {
        donorStats[orgName] = {
          'count': 0,
          'totalWeight': 0.0,
        };
      }
      donorStats[orgName]!['count'] = (donorStats[orgName]!['count'] as int) + 1;
      if (weight != null) {
        final weightValue = (weight is int) ? weight.toDouble() : weight;
        donorStats[orgName]!['totalWeight'] =
            (donorStats[orgName]!['totalWeight'] as double) + weightValue;
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  context,
                  'Total Donations',
                  totalDonations.toString(),
                  Icons.volunteer_activism,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  context,
                  'Total Weight',
                  '${totalWeight.toStringAsFixed(1)} kg',
                  Icons.scale,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Food Categories Chart
          if (foodCategories.isNotEmpty) ...[
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Food Categories Distribution',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 250,
                      child: _buildPieChart(foodCategories),
                    ),
                    const SizedBox(height: 16),
                    _buildLegend(foodCategories),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Donor Statistics
          if (donorStats.isNotEmpty) ...[
            const Text(
              'Donor Statistics',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...donorStats.entries.map((entry) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(entry.key),
                  subtitle: Text(
                    '${entry.value['count']} donation(s), '
                    '${(entry.value['totalWeight'] as double).toStringAsFixed(1)} kg',
                  ),
                ),
              );
            }),
            const SizedBox(height: 24),
          ],

          // Export button
          ElevatedButton.icon(
            onPressed: () => _exportReport(context, donations, totalDonations, totalWeight, foodCategories, donorStats),
            icon: const Icon(Icons.download),
            label: const Text('Copy Summary'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPieChart(Map<String, int> categories) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.indigo,
      Colors.pink,
      Colors.cyan,
    ];

    int total = categories.values.fold(0, (sum, count) => sum + count);
    int colorIndex = 0;

    return PieChart(
      PieChartData(
        sections: categories.entries.map((entry) {
          final percentage = (entry.value / total * 100);
          final color = colors[colorIndex % colors.length];
          colorIndex++;

          return PieChartSectionData(
            value: entry.value.toDouble(),
            title: '${percentage.toStringAsFixed(1)}%',
            color: color,
            radius: 100,
            titleStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          );
        }).toList(),
        sectionsSpace: 2,
        centerSpaceRadius: 0,
      ),
    );
  }

  Widget _buildLegend(Map<String, int> categories) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.indigo,
      Colors.pink,
      Colors.cyan,
    ];

    int colorIndex = 0;

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: categories.entries.map((entry) {
        final color = colors[colorIndex % colors.length];
        colorIndex++;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${entry.key} (${entry.value})',
              style: const TextStyle(fontSize: 13),
            ),
          ],
        );
      }).toList(),
    );
  }

  Future<void> _selectMonth(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = picked;
      });
    }
  }

  Future<void> _exportReport(
    BuildContext context,
    List<QueryDocumentSnapshot> donations,
    int totalDonations,
    double totalWeight,
    Map<String, int> foodCategories,
    Map<String, Map<String, dynamic>> donorStats,
  ) async {
    final dateFormat = DateFormat('MMMM yyyy');
    final monthStr = dateFormat.format(_selectedMonth);

    final buffer = StringBuffer();
    buffer.writeln('Monthly Donation Report - $monthStr');
    buffer.writeln('=' * 50);
    buffer.writeln();
    buffer.writeln('Summary:');
    buffer.writeln('  Total Donations: $totalDonations');
    buffer.writeln('  Total Weight: ${totalWeight.toStringAsFixed(1)} kg');
    buffer.writeln();
    buffer.writeln('Food Categories:');
    for (var entry in foodCategories.entries) {
      buffer.writeln('  ${entry.key}: ${entry.value}');
    }
    buffer.writeln();
    buffer.writeln('Donor Statistics:');
    for (var entry in donorStats.entries) {
      buffer.writeln('  ${entry.key}:');
      buffer.writeln('    - Count: ${entry.value['count']}');
      buffer.writeln('    - Total Weight: ${(entry.value['totalWeight'] as double).toStringAsFixed(1)} kg');
    }

    final summary = buffer.toString();

    await Clipboard.setData(ClipboardData(text: summary));

    if (context.mounted) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Report Summary'),
          content: SingleChildScrollView(
            child: Text(summary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: summary));
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Summary copied to clipboard'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text('Copy Again'),
            ),
          ],
        ),
      );
    }
  }
}

