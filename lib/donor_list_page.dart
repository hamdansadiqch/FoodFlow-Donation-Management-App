import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'donor_history_page.dart';
import 'utils/error_handler.dart';

/// Page listing all donors (inferred from donations or separate collection)
class DonorListPage extends StatelessWidget {
  const DonorListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donor List'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('donations')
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

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.business_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No donors found',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          // Extract unique donors from donations
          final donations = snapshot.data!.docs;
          final Map<String, Map<String, dynamic>> donorsMap = {};

          for (var doc in donations) {
            final data = doc.data() as Map<String, dynamic>;
            final orgName = data['organizationName'] ?? '';
            if (orgName.isNotEmpty && !donorsMap.containsKey(orgName)) {
              donorsMap[orgName] = {
                'name': orgName,
                'contactName': '${data['firstName'] ?? ''} ${data['lastName'] ?? ''}'.trim(),
                'phoneNumber': data['phoneNumber'] ?? '',
                'email': data['email'] ?? '',
                'address': data['location'] ?? '',
              };
            }
          }

          final donors = donorsMap.values.toList();
          donors.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

          if (donors.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.business_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No donors found',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: donors.length,
            itemBuilder: (context, index) {
              final donor = donors[index];
              final name = donor['name'] as String;
              final contactName = donor['contactName'] as String;
              final phoneNumber = donor['phoneNumber'] as String;
              final email = donor['email'] as String;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    child: Icon(
                      Icons.business,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (contactName.isNotEmpty) Text('Contact: $contactName'),
                      if (email.isNotEmpty) Text(email),
                      if (phoneNumber.isNotEmpty) Text(phoneNumber),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => DonorHistoryPage(
                          donorName: name,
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

