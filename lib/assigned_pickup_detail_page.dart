import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'complete_pickup_page.dart';

/// Detail view for an assigned pickup (driver can view details and complete)
class AssignedPickupDetailPage extends StatelessWidget {
  final String donationId;
  final Map<String, dynamic> donationData;

  const AssignedPickupDetailPage({
    super.key,
    required this.donationId,
    required this.donationData,
  });

  @override
  Widget build(BuildContext context) {
    final firstName = donationData['firstName'] ?? '';
    final lastName = donationData['lastName'] ?? '';
    final organization = donationData['organizationName'] ?? '';
    final phone = donationData['phoneNumber'] ?? 'N/A';
    final email = donationData['email'] ?? 'N/A';
    final foodType = donationData['foodType'] ?? '';
    final description = donationData['description'] ?? 'No description';
    final weightKg = donationData['weightKg'];
    final numberOfBoxes = donationData['numberOfBoxes'] ?? 0;
    final location = donationData['location'] ?? 'N/A';
    final status = donationData['status'] ?? 'scheduled';

    final pickupDate = donationData['pickupDate'] as Timestamp?;
    String pickupDateStr = 'N/A';
    if (pickupDate != null) {
      final date = pickupDate.toDate();
      pickupDateStr = '${date.day}/${date.month}/${date.year}';
    }

    final bool isCompleted = status == 'completed';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pickup Details'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status indicator
            Card(
              color: isCompleted ? Colors.green.shade50 : Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      isCompleted ? Icons.check_circle : Icons.pending,
                      color: isCompleted ? Colors.green : Colors.orange,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status: ${status.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isCompleted ? Colors.green : Colors.orange,
                            ),
                          ),
                          if (!isCompleted)
                            const Text(
                              'Ready for pickup',
                              style: TextStyle(fontSize: 14),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            const Text(
              'Donor Information',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _detailItem('Donor Name', '$firstName $lastName'.trim()),
            _detailItem('Organization', organization),
            _detailItem('Phone', phone),
            _detailItem('Email', email),
            const SizedBox(height: 24),

            const Text(
              'Donation Details',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _detailItem('Food Type', foodType),
            if (weightKg != null)
              _detailItem('Estimated Weight', '${weightKg.toStringAsFixed(1)} kg'),
            _detailItem('Number of Boxes', numberOfBoxes.toString()),
            _detailItem('Description', description),
            const SizedBox(height: 24),

            const Text(
              'Pickup Information',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _detailItem('Pickup Date', pickupDateStr),
            _detailItem('Location', location),
            const SizedBox(height: 32),

            // Complete button (only if not completed)
            if (!isCompleted)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CompletePickupPage(
                        donationId: donationId,
                        donationData: donationData,
                      ),
                    ),
                  ).then((_) {
                    // Refresh or navigate back
                    Navigator.of(context).pop();
                  });
                },
                icon: const Icon(Icons.check_circle),
                label: const Text('Complete Pickup'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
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
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }
}

