import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'volunteer_donation_history_for_admin.dart';
import 'utils/error_handler.dart';

/// Admin page listing all volunteers/drivers
class AdminVolunteerListPage extends StatelessWidget {
  const AdminVolunteerListPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Note: AppBar is handled by DashboardPage
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'driver')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(
                      ErrorHandler.getOperationErrorMessage('load_data', snapshot.error),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.red[700],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people_outline, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No volunteers found',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Register drivers to see them here.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          // Sort client-side to avoid Firestore index requirement
          final volunteers = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final aName = (a.data() as Map<String, dynamic>)['fullName'] ?? 
                           (a.data() as Map<String, dynamic>)['email'] ?? '';
              final bName = (b.data() as Map<String, dynamic>)['fullName'] ?? 
                           (b.data() as Map<String, dynamic>)['email'] ?? '';
              return aName.toString().toLowerCase().compareTo(bName.toString().toLowerCase());
            });

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: volunteers.length,
            itemBuilder: (context, index) {
              final doc = volunteers[index];
              final data = doc.data() as Map<String, dynamic>;
              final fullName = data['fullName'] ?? data['email'] ?? 'Unknown';
              final email = data['email'] ?? 'N/A';
              final phoneNumber = data['phoneNumber'] ?? '';

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.person,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(email),
                      if (phoneNumber.isNotEmpty) Text(phoneNumber),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => VolunteerDonationHistoryForAdminPage(
                          volunteerUid: doc.id,
                          volunteerName: fullName,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

