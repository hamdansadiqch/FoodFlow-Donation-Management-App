import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'assigned_pickup_detail_page.dart';
import 'utils/error_handler.dart';

/// Driver dashboard showing assigned pickups (status != 'completed')
class DriverAssignedPickupsPage extends StatelessWidget {
  const DriverAssignedPickupsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      return const Scaffold(
        body: Center(child: Text('Not authenticated')),
      );
    }

    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('donations')
            .where('assignedToUid', isEqualTo: currentUser.uid)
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

          var donations = snapshot.data?.docs ?? [];
          
          // Filter out completed donations on client side (since Firestore doesn't support isNotEqualTo with orderBy easily)
          donations = donations.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'] ?? 'scheduled';
            return status != 'completed';
          }).toList();
          
          // Sort by pickupDate on client side (to avoid needing composite index)
          donations.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>;
            final bData = b.data() as Map<String, dynamic>;
            final aDate = aData['pickupDate'] as Timestamp?;
            final bDate = bData['pickupDate'] as Timestamp?;
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return bDate.compareTo(aDate); // Descending (newest first)
          });

          if (donations.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No assigned pickups',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'New assignments will appear here',
                      style: TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: donations.length,
            itemBuilder: (context, index) {
              final doc = donations[index];
              final data = doc.data() as Map<String, dynamic>;
              return _buildPickupCard(context, doc.id, data);
            },
          );
        },
      ),
    );
  }

  Widget _buildPickupCard(BuildContext context, String docId, Map<String, dynamic> data) {
    final firstName = data['firstName'] ?? '';
    final lastName = data['lastName'] ?? '';
    final organization = data['organizationName'] ?? '';
    final foodType = data['foodType'] ?? '';
    final status = data['status'] ?? 'scheduled';
    final pickupDate = data['pickupDate'] as Timestamp?;
    final location = data['location'] ?? '';

    String dateStr = 'N/A';
    if (pickupDate != null) {
      final date = pickupDate.toDate();
      dateStr = '${date.day}/${date.month}/${date.year}';
    }

    Color statusColor = Colors.blue;
    if (status == 'completed') {
      statusColor = Colors.green;
    } else if (status == 'scheduled') {
      statusColor = Colors.orange;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            Icons.local_shipping,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          organization.isNotEmpty ? organization : '$firstName $lastName',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$dateStr • $location'),
            Text('Food: $foodType', style: const TextStyle(fontSize: 12)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Chip(
              label: Text(
                status.toUpperCase(),
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
              backgroundColor: statusColor.withOpacity(0.2),
              side: BorderSide(color: statusColor),
              labelStyle: TextStyle(color: statusColor),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AssignedPickupDetailPage(
                donationId: docId,
                donationData: data,
              ),
            ),
          );
        },
      ),
    );
  }
}

