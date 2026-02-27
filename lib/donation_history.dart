import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'utils/error_handler.dart';

class VolunteerPickupHistoryPage extends StatefulWidget {
  const VolunteerPickupHistoryPage({super.key});

  @override
  State<VolunteerPickupHistoryPage> createState() => _VolunteerPickupHistoryPageState();
}

class _VolunteerPickupHistoryPageState extends State<VolunteerPickupHistoryPage> {
  String _sortMode = "pickupDate"; // default sort
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  String _getSortLabel() {
    switch (_sortMode) {
      case "pickupDate":
        return "Pickup Date";
      case "foodType":
        return "Food Type";
      case "timestamp":
        return "Submission Date";
      default:
        return "Pickup Date";
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search and Sort Section
          Container(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: "Search by name, donor, or food type...",
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = "";
                        });
                      },
                    )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Sort Dropdown
                Row(
                  children: [
                    const Text(
                      "Sort by:",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        setState(() {
                          _sortMode = value;
                        });
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: "pickupDate",
                          child: Text("Pickup Date"),
                        ),
                        PopupMenuItem(
                          value: "foodType",
                          child: Text("Food Type"),
                        ),
                        PopupMenuItem(
                          value: "timestamp",
                          child: Text("Submission Date"),
                        ),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _getSortLabel(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Theme.of(context).colorScheme.primary,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Content Section
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('donations')
                  .orderBy(_sortMode, descending: true)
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
                          Icon(Icons.inbox, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No pickups recorded yet',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                var docs = snapshot.data!.docs;

                // Filter based on search query
                if (_searchQuery.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final personName = "${data['firstName']} ${data['lastName']}".toLowerCase();
                    final donor = (data['organizationName'] ?? "").toLowerCase();
                    final food = (data['foodType'] ?? "").toLowerCase();

                    return personName.contains(_searchQuery) ||
                        donor.contains(_searchQuery) ||
                        food.contains(_searchQuery);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No results found',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;

                    final personPickingUp = "${data['firstName']} ${data['lastName']}".trim();
                    final donorName = data['organizationName'] ?? "Unknown";
                    final foodType = data['foodType'] ?? "Unknown";
                    final weightKg = data['weightKg'];
                    final phoneNumber = data['phoneNumber'] ?? "N/A";
                    final email = data['email'] ?? "N/A";
                    final description = data['description'] ?? 'No description';
                    final submittedBy = data['submittedByName'] ?? 'Unknown';

                    final pickupDate = data["pickupDate"]?.toDate();
                    final submittedDate = data["timestamp"]?.toDate();

                    String pickupDateStr = 'N/A';
                    if (pickupDate != null) {
                      pickupDateStr = "${pickupDate.day}/${pickupDate.month}/${pickupDate.year}";
                    }

                    String submittedDateStr = 'N/A';
                    if (submittedDate != null) {
                      final now = DateTime.now();
                      final diff = now.difference(submittedDate);

                      if (diff.inDays > 0) {
                        submittedDateStr = '${diff.inDays}d ago';
                      } else if (diff.inHours > 0) {
                        submittedDateStr = '${diff.inHours}h ago';
                      } else if (diff.inMinutes > 0) {
                        submittedDateStr = '${diff.inMinutes}m ago';
                      } else {
                        submittedDateStr = 'Just now';
                      }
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
                          personPickingUp,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(donorName),
                        trailing: Text(
                          submittedDateStr,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => Dialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              backgroundColor: Theme.of(context).colorScheme.surface,
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.info_outline,
                                            color: Theme.of(context).colorScheme.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            'Pickup Details',
                                            style: TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context).colorScheme.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 24),
                                      _detailItem('Person Picking Up', personPickingUp),
                                      _detailItem('Donor Organization', donorName),
                                      _detailItem('Phone', phoneNumber),
                                      _detailItem('Email', email),
                                      _detailItem('Food Type', foodType),
                                      if (weightKg != null)
                                        _detailItem('Weight', '${weightKg.toStringAsFixed(1)} kg'),
                                      _detailItem('Description', description),
                                      _detailItem('Pickup Date', pickupDateStr),
                                      _detailItem('Submitted By', submittedBy),
                                      _detailItem('Order Submitted', submittedDateStr),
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
                  },
                );
              },
            ),
          ),
        ],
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
}