import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'widgets/donation_list_widget.dart';
import 'admin_form.dart';

/// Page showing donation history for a specific donor
class DonorHistoryPage extends StatelessWidget {
  final String donorName;

  const DonorHistoryPage({
    super.key,
    required this.donorName,
  });

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final staffName = currentUser?.displayName ?? currentUser?.email?.split('@')[0] ?? 'Admin';
    final staffEmail = currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text('$donorName History'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: DonationListWidget(
        query: FirebaseFirestore.instance
            .collection('donations')
            .where('organizationName', isEqualTo: donorName),
        searchHint: 'Search donations...',
        allowEdit: true,
        onEdit: (donationId, data) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => DonationFormPage(
                staffName: staffName,
                staffEmail: staffEmail,
                donationId: donationId,
                existingData: data,
                onSubmitSuccess: () {
                  Navigator.of(context).pop();
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

