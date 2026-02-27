import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/error_handler.dart';

/// Generic reusable donation list widget that supports filtering, search, and sorting
class DonationListWidget extends StatefulWidget {
  final Query<Map<String, dynamic>> query;
  final String? searchHint;
  final bool allowEdit;
  final bool allowComplete;
  final Function(String donationId, Map<String, dynamic> data)? onTap;
  final Function(String donationId, Map<String, dynamic> data)? onEdit;
  final Function(String donationId, Map<String, dynamic> data)? onComplete;
  final String? filterStatus; // Optional status filter (applied client-side to avoid index)

  const DonationListWidget({
    super.key,
    required this.query,
    this.searchHint,
    this.allowEdit = false,
    this.allowComplete = false,
    this.onTap,
    this.onEdit,
    this.onComplete,
    this.filterStatus,
  });

  @override
  State<DonationListWidget> createState() => _DonationListWidgetState();
}

class _DonationListWidgetState extends State<DonationListWidget> {
  String _sortMode = "pickupDate";
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  String _getSortLabel() {
    switch (_sortMode) {
      case "pickupDate":
        return "Pickup Date";
      case "foodType":
        return "Food Type";
      case "createdAt":
        return "Created Date";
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
    return Column(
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
                  hintText: widget.searchHint ?? "Search by name, donor, or food type...",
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
                        value: "createdAt",
                        child: Text("Created Date"),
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
            // Avoid adding orderBy if query already has where clauses that would require composite index
            // We'll sort on client side instead
            stream: widget.query.snapshots(),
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
                          'No donations found',
                          style: TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              }

              var docs = snapshot.data!.docs;

              // Filter by status if specified (client-side to avoid composite index)
              if (widget.filterStatus != null) {
                docs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final status = data['status'] ?? 'scheduled';
                  return status == widget.filterStatus;
                }).toList();
              }

              // Filter based on search query
              if (_searchQuery.isNotEmpty) {
                docs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final personName = "${data['firstName'] ?? ''} ${data['lastName'] ?? ''}".toLowerCase();
                  final donor = (data['organizationName'] ?? "").toLowerCase();
                  final food = (data['foodType'] ?? "").toLowerCase();
                  final status = (data['status'] ?? "").toLowerCase();

                  return personName.contains(_searchQuery) ||
                      donor.contains(_searchQuery) ||
                      food.contains(_searchQuery) ||
                      status.contains(_searchQuery);
                }).toList();
              }

              // Client-side sorting to avoid needing composite indexes
              if (_sortMode == "pickupDate") {
                docs = docs.toList()..sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aDate = aData['pickupDate'] as Timestamp?;
                  final bDate = bData['pickupDate'] as Timestamp?;
                  if (aDate == null && bDate == null) return 0;
                  if (aDate == null) return 1;
                  if (bDate == null) return -1;
                  return bDate.compareTo(aDate); // Descending
                });
              } else if (_sortMode == "createdAt") {
                docs = docs.toList()..sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aDate = aData['createdAt'] as Timestamp? ?? aData['timestamp'] as Timestamp?;
                  final bDate = bData['createdAt'] as Timestamp? ?? bData['timestamp'] as Timestamp?;
                  if (aDate == null && bDate == null) return 0;
                  if (aDate == null) return 1;
                  if (bDate == null) return -1;
                  return bDate.compareTo(aDate); // Descending
                });
              } else if (_sortMode == "timestamp") {
                docs = docs.toList()..sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aDate = aData['timestamp'] as Timestamp? ?? aData['createdAt'] as Timestamp?;
                  final bDate = bData['timestamp'] as Timestamp? ?? bData['createdAt'] as Timestamp?;
                  if (aDate == null && bDate == null) return 0;
                  if (aDate == null) return 1;
                  if (bDate == null) return -1;
                  return bDate.compareTo(aDate); // Descending
                });
              }

              // Sort by food type
              if (_sortMode == "foodType") {
                docs = docs.toList()..sort((a, b) {
                  final aData = a.data() as Map<String, dynamic>;
                  final bData = b.data() as Map<String, dynamic>;
                  final aType = (aData['foodType'] ?? '').toString().toLowerCase();
                  final bType = (bData['foodType'] ?? '').toString().toLowerCase();
                  return aType.compareTo(bType);
                });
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
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  return _buildDonationCard(context, doc.id, data);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDonationCard(BuildContext context, String docId, Map<String, dynamic> data) {
    final firstName = data['firstName'] ?? '';
    final lastName = data['lastName'] ?? '';
    final organization = data['organizationName'] ?? '';
    final foodType = data['foodType'] ?? '';
    final status = data['status'] ?? 'scheduled';
    final pickupDate = data['pickupDate'] as Timestamp?;
    final location = data['location'] ?? '';
    final assignedToName = data['assignedToName'] ?? '';
    
    String dateStr = 'N/A';
    if (pickupDate != null) {
      final date = pickupDate.toDate();
      dateStr = '${date.day}/${date.month}/${date.year}';
    }

    // Status chip color
    Color statusColor = Colors.orange;
    if (status == 'completed') {
      statusColor = Colors.green;
    } else if (status == 'scheduled') {
      statusColor = Colors.blue;
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Icon(
            status == 'completed' ? Icons.check_circle : Icons.local_shipping,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        title: Text(
          '$firstName $lastName'.trim(),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (organization.isNotEmpty) Text(organization),
            Text('$dateStr • $location'),
            if (assignedToName.isNotEmpty)
              Text('Assigned to: $assignedToName', style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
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
            if (widget.allowComplete && status != 'completed')
              const SizedBox(height: 4),
            if (widget.allowComplete && status != 'completed')
              IconButton(
                icon: const Icon(Icons.check, size: 20),
                onPressed: () => widget.onComplete?.call(docId, data),
                tooltip: 'Complete pickup',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
        onTap: () {
          if (widget.onTap != null) {
            widget.onTap!(docId, data);
          } else if (widget.onEdit != null && widget.allowEdit) {
            // Check if donation is completed - don't allow editing completed donations
            final status = data['status'] ?? 'scheduled';
            if (status == 'completed') {
              // Show read-only dialog for completed donations
              _showDetailsDialog(context, data);
            } else {
              // If edit is enabled and not completed, navigate to edit page via onEdit callback
              widget.onEdit!(docId, data);
            }
          } else {
            // Otherwise show read-only dialog
            _showDetailsDialog(context, data);
          }
        },
      ),
    );
  }

  void _showDetailsDialog(BuildContext context, Map<String, dynamic> data) {
    // Note: donationId must be passed via onTap if editing is needed
    // The dialog is read-only by default
    showDialog(
      context: context,
      builder: (context) => _DonationDetailsDialog(
        data: data,
        allowEdit: widget.allowEdit,
        onEdit: null, // Read-only dialog - use onTap with onEdit callback instead
      ),
    );
  }
}

/// Details dialog for displaying donation information
class _DonationDetailsDialog extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool allowEdit;
  final VoidCallback? onEdit;

  const _DonationDetailsDialog({
    required this.data,
    this.allowEdit = false,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final firstName = data['firstName'] ?? '';
    final lastName = data['lastName'] ?? '';
    final organization = data['organizationName'] ?? '';
    final phone = data['phoneNumber'] ?? 'N/A';
    final email = data['email'] ?? 'N/A';
    final foodType = data['foodType'] ?? '';
    final description = data['description'] ?? 'No description';
    final weightKg = data['weightKg'];
    final numberOfBoxes = data['numberOfBoxes'] ?? 0;
    final location = data['location'] ?? 'N/A';
    final status = data['status'] ?? 'scheduled';
    final assignedToName = data['assignedToName'] ?? '';
    final submittedByName = data['submittedByName'] ?? 'Unknown';
    final pickupLat = data['pickupLat'];
    final pickupLng = data['pickupLng'];
    
    final pickupDate = data['pickupDate'] as Timestamp?;
    final createdAt = data['createdAt'] as Timestamp?;
    final timestamp = data['timestamp'] as Timestamp?;
    final completedAt = data['completedAt'] as Timestamp?;

    String pickupDateStr = 'N/A';
    if (pickupDate != null) {
      final date = pickupDate.toDate();
      pickupDateStr = '${date.day}/${date.month}/${date.year}';
    }

    String createdAtStr = 'N/A';
    if (createdAt != null) {
      final date = createdAt.toDate();
      createdAtStr = '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } else if (timestamp != null) {
      final date = timestamp.toDate();
      createdAtStr = '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }

    String completedAtStr = 'N/A';
    if (completedAt != null) {
      final date = completedAt.toDate();
      completedAtStr = '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
              _detailItem('Donor Name', '$firstName $lastName'.trim()),
              _detailItem('Organization', organization),
              _detailItem('Phone', phone),
              _detailItem('Email', email),
              _detailItem('Food Type', foodType),
              if (weightKg != null)
                _detailItem('Weight', '${weightKg.toStringAsFixed(1)} kg'),
              _detailItem('Number of Boxes', numberOfBoxes.toString()),
              _detailItem('Description', description),
              _detailItem('Pickup Date', pickupDateStr),
              _detailItem('Location', location),
              if (pickupLat != null && pickupLng != null)
                _detailItem('GPS Coordinates', 'Lat: $pickupLat, Lng: $pickupLng'),
              _detailItem('Status', status.toUpperCase()),
              if (assignedToName.isNotEmpty)
                _detailItem('Assigned To', assignedToName),
              _detailItem('Submitted By', submittedByName),
              _detailItem('Created', createdAtStr),
              if (completedAtStr != 'N/A')
                _detailItem('Completed At', completedAtStr),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (allowEdit && onEdit != null)
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onEdit?.call();
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    label: const Text('Close'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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

