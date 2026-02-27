import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'donor_list_page.dart';
import 'admin_form.dart';
import 'monthly_reports_page.dart';

/// Admin "More" page with donor list, donation form, and monthly reports
class AdminMorePage extends StatelessWidget {
  final String staffName;
  final String staffEmail;

  const AdminMorePage({
    super.key,
    required this.staffName,
    required this.staffEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Admin Tools',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),

            // Donor List Button
            _buildActionCard(
              context,
              icon: Icons.business,
              title: 'Donor List',
              subtitle: 'View and manage donors',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DonorListPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Food Donation Form Button
            _buildActionCard(
              context,
              icon: Icons.add_circle,
              title: 'Create Donation',
              subtitle: 'Create a new donation pickup job',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => DonationFormPage(
                      staffName: staffName,
                      staffEmail: staffEmail,
                      onSubmitSuccess: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),

            // Monthly Reports Button
            _buildActionCard(
              context,
              icon: Icons.assessment,
              title: 'Monthly Reports',
              subtitle: 'Generate and view monthly donation reports',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MonthlyReportsPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

