import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'widgets/donation_list_widget.dart';
import 'admin_form.dart';

/// Admin view of a specific volunteer's donation history with edit capability
class VolunteerDonationHistoryForAdminPage extends StatelessWidget {
  final String volunteerUid;
  final String volunteerName;

  const VolunteerDonationHistoryForAdminPage({
    super.key,
    required this.volunteerUid,
    required this.volunteerName,
  });

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final staffName = currentUser?.displayName ?? currentUser?.email?.split('@')[0] ?? 'Admin';
    final staffEmail = currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text('$volunteerName\'s History'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: DonationListWidget(
        query: FirebaseFirestore.instance
            .collection('donations')
            .where('assignedToUid', isEqualTo: volunteerUid),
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

