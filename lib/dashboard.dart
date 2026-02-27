import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'login.dart';
import 'admin_form.dart';
import 'admin_volunteer_list.dart';
import 'admin_more_page.dart';
import 'driver_assigned_pickups.dart';
import 'widgets/donation_list_widget.dart';
import 'profile_page.dart';
import 'utils/error_handler.dart';

class DashboardPage extends StatefulWidget {
  final String staffName;
  final String staffEmail;
  final String userRole; // 'supervisor', 'admin', or 'driver'

  const DashboardPage({
    super.key,
    required this.staffName,
    required this.staffEmail,
    required this.userRole,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedIndex = 0;

  // Check if user is supervisor or admin
  bool get _isSupervisorOrAdmin {
    final role = widget.userRole.toLowerCase();
    return role == 'supervisor' || role == 'admin';
  }

  Future<void> _logout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const LoginPage(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorHandler.getOperationErrorMessage('logout', e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the title based on selected tab
    String appBarTitle = 'Food Donation Dashboard';
    if (_isSupervisorOrAdmin) {
      switch (_selectedIndex) {
        case 0:
          appBarTitle = 'Dashboard';
          break;
        case 1:
          appBarTitle = 'Volunteers';
          break;
        case 2:
          appBarTitle = 'Admin Tools';
          break;
      }
    } else {
      switch (_selectedIndex) {
        case 0:
          appBarTitle = 'Assigned Pickups';
          break;
        case 1:
          appBarTitle = 'History';
          break;
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(appBarTitle),
        centerTitle: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle),
            offset: const Offset(0, 50),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              } else if (value == 'profile') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProfilePage(
                      staffName: widget.staffName,
                      staffEmail: widget.staffEmail,
                    ),
                  ),
                );
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem<String>(
                value: 'info',
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.staffName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      widget.staffEmail,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    Text(
                      'Role: ${widget.userRole.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const Divider(),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person, size: 20),
                    SizedBox(width: 8),
                    Text('Profile'),
                  ],
                ),
              ),
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 20),
                    SizedBox(width: 8),
                    Text('Sign Out'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _buildTabChildren(),
      ),
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedIndex: _selectedIndex,
        destinations: _buildNavigationDestinations(),
      ),
    );
  }

  Widget _buildAdminDashboard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('donations')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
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
                    style: const TextStyle(fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final donations = snapshot.data?.docs ?? [];

        // Calculate statistics
        final totalDonations = donations.length;
        double totalWeight = 0;
        Map<String, int> foodCategories = {};

        for (var doc in donations) {
          final data = doc.data() as Map<String, dynamic>;
          final weight = data['weightKg'];
          if (weight != null) {
            totalWeight += (weight is int) ? weight.toDouble() : weight;
          }

          // Count food categories
          final foodType = data['foodType'] ?? 'Other';
          foodCategories[foodType] = (foodCategories[foodType] ?? 0) + 1;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Statistics Cards
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      'Total Donations',
                      totalDonations.toString(),
                      Icons.volunteer_activism,
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      'Total Weight',
                      '${totalWeight.toStringAsFixed(1)} kg',
                      Icons.scale,
                      Colors.green,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Pie Chart Section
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
                const SizedBox(height: 16),
              ],

              // Additional stats
              Row(
                children: [
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .where('role', isEqualTo: 'driver')
                          .snapshots(),
                      builder: (context, snapshot) {
                        final driverCount = snapshot.data?.docs.length ?? 0;
                        return _buildStatCard(
                          'Active Drivers',
                          driverCount.toString(),
                          Icons.people,
                          Colors.purple,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('donations')
                          .where('status', isEqualTo: 'completed')
                          .snapshots(),
                      builder: (context, snapshot) {
                        final completedCount = snapshot.data?.docs.length ?? 0;
                        return _buildStatCard(
                          'Completed',
                          completedCount.toString(),
                          Icons.check_circle,
                          Colors.green,
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Recent Donations Header
              const Text(
                'Recent Donations',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              // Donations List
              if (donations.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Column(
                      children: [
                        Icon(Icons.inbox, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No donations yet',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: donations.length > 5 ? 5 : donations.length,
                  itemBuilder: (context, index) {
                    final doc = donations[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return _buildDonationCard(data);
                  },
                ),
            ],
          ),
        );
      },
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

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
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

  Widget _buildDonationCard(Map<String, dynamic> data) {
    final firstName = data['firstName'] ?? '';
    final lastName = data['lastName'] ?? '';
    final organization = data['organizationName'] ?? '';
    final foodType = data['foodType'] ?? '';
    final weight = data['weightKg'];
    final timestamp = data['timestamp'] as Timestamp?;
    final phone = data['phoneNumber'] ?? 'N/A';
    final email = data['email'] ?? 'N/A';
    final description = data['description'] ?? 'No description';
    final submittedBy = data['submittedByName'] ?? 'Unknown';

    String dateStr = 'Just now';
    if (timestamp != null) {
      final date = timestamp.toDate();
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inDays > 0) {
        dateStr = '${diff.inDays}d ago';
      } else if (diff.inHours > 0) {
        dateStr = '${diff.inHours}h ago';
      } else if (diff.inMinutes > 0) {
        dateStr = '${diff.inMinutes}m ago';
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(Icons.restaurant, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          '$firstName $lastName',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(organization),
        trailing: Text(dateStr, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        onTap: () {
          showDialog(
            context: context,
            builder: (context) => Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            'Donation Details',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _detailItem('Donor', '$firstName $lastName'),
                      _detailItem('Organization', organization),
                      _detailItem('Phone', phone),
                      _detailItem('Email', email),
                      _detailItem('Food Type', foodType),
                      if (weight != null)
                        _detailItem('Weight', '${weight.toStringAsFixed(1)} kg'),
                      _detailItem('Description', description),
                      _detailItem('Submitted By', submittedBy),
                      _detailItem('Submitted', dateStr),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                          label: const Text('Close'),
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _detailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 15),
          ),
        ],
      ),
    );
  }

  // Build navigation destinations based on user role
  List<NavigationDestination> _buildNavigationDestinations() {
    if (_isSupervisorOrAdmin) {
      // Admin: Dashboard, Volunteers, More
      return const [
        NavigationDestination(
          icon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.people),
          label: 'Volunteers',
        ),
        NavigationDestination(
          icon: Icon(Icons.more_horiz),
          label: 'More',
        ),
      ];
    } else {
      // Driver: Assigned Pickups, History
      return const [
        NavigationDestination(
          icon: Icon(Icons.local_shipping),
          label: 'Assigned',
        ),
        NavigationDestination(
          icon: Icon(Icons.history),
          label: 'History',
        ),
      ];
    }
  }

  // Build tab children based on user role
  List<Widget> _buildTabChildren() {
    if (_isSupervisorOrAdmin) {
      // Admin: 0=Dashboard, 1=Volunteers, 2=More
      return [
        _buildAdminDashboard(),
        const AdminVolunteerListPage(),
        AdminMorePage(
          staffName: widget.staffName,
          staffEmail: widget.staffEmail,
        ),
      ];
    } else {
      // Driver: 0=Assigned Pickups, 1=History
      return [
        const DriverAssignedPickupsPage(),
        _buildDriverHistory(),
      ];
    }
  }

  Widget _buildDriverHistory() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Center(child: Text('Not authenticated'));
    }

    // Query without status filter to avoid needing composite index
    // Filter on client side in DonationListWidget
    return DonationListWidget(
      query: FirebaseFirestore.instance
          .collection('donations')
          .where('assignedToUid', isEqualTo: currentUser.uid),
      searchHint: 'Search completed pickups...',
      allowEdit: false,
      allowComplete: false,
      filterStatus: 'completed', // Filter for completed pickups only
    );
  }
}