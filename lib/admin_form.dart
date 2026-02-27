import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'utils/error_handler.dart';

class DonationFormPage extends StatefulWidget {
  final String staffName;
  final String staffEmail;
  final VoidCallback onSubmitSuccess;
  final String? donationId; // If provided, this is edit mode
  final Map<String, dynamic>? existingData; // Existing donation data for edit mode

  const DonationFormPage({
    super.key,
    required this.staffName,
    required this.staffEmail,
    required this.onSubmitSuccess,
    this.donationId,
    this.existingData,
  });

  @override
  State<DonationFormPage> createState() => _DonationFormPageState();
}

class _DonationFormPageState extends State<DonationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _organizationController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _weightController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedFoodType;
  String? _selectedDriverUid;
  String? _selectedDriverName;
  bool _isSubmitting = false;
  int _numberOfBoxes = 1;
  DateTime? _selectedPickupDate;
  bool _isEditMode = false;
  bool _isCompleted = false; // Track if donation is completed

  final List<String> _foodTypes = [
    'Fresh Produce',
    'Canned Goods',
    'Baked Goods',
    'Prepared Meals',
    'Frozen Foods',
    'Dairy Products',
    'Meat/Protein',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.donationId != null && widget.existingData != null;
    if (_isEditMode && widget.existingData != null) {
      // Check if donation is completed
      final status = widget.existingData!['status'] ?? 'scheduled';
      _isCompleted = status == 'completed';
      _loadExistingData();
    }
  }

  void _loadExistingData() {
    final data = widget.existingData!;
    _firstNameController.text = data['firstName'] ?? '';
    _lastNameController.text = data['lastName'] ?? '';
    _organizationController.text = data['organizationName'] ?? '';
    _phoneController.text = data['phoneNumber'] ?? '';
    _emailController.text = data['email'] ?? '';
    _selectedFoodType = data['foodType'];
    _descriptionController.text = data['description'] ?? '';
    _weightController.text = data['weightKg']?.toString() ?? '';
    _numberOfBoxes = data['numberOfBoxes'] ?? 1;
    _locationController.text = data['location'] ?? '';
    _selectedDriverUid = data['assignedToUid'];
    _selectedDriverName = data['assignedToName'];
    
    final pickupDate = data['pickupDate'] as Timestamp?;
    if (pickupDate != null) {
      _selectedPickupDate = pickupDate.toDate();
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _organizationController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _descriptionController.dispose();
    _weightController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectPickupDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedPickupDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && picked != _selectedPickupDate) {
      setState(() {
        _selectedPickupDate = picked;
      });
    }
  }

  void _incrementBoxes() {
    setState(() {
      _numberOfBoxes++;
    });
  }

  void _decrementBoxes() {
    if (_numberOfBoxes > 1) {
      setState(() {
        _numberOfBoxes--;
      });
    }
  }

  Future<void> _submitForm() async {
    // Prevent editing if donation is completed
    if (_isCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot edit completed donations.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      if (_selectedPickupDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a pickup date'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        final donationData = <String, dynamic>{
          'firstName': _firstNameController.text,
          'lastName': _lastNameController.text,
          'organizationName': _organizationController.text,
          'phoneNumber': _phoneController.text,
          'email': _emailController.text,
          'foodType': _selectedFoodType,
          'description': _descriptionController.text,
          'weightKg': _weightController.text.isNotEmpty
              ? double.tryParse(_weightController.text)
              : null,
          'numberOfBoxes': _numberOfBoxes,
          'pickupDate': Timestamp.fromDate(_selectedPickupDate!),
          'location': _locationController.text,
          'submittedBy': widget.staffEmail,
          'submittedByName': widget.staffName,
          'submittedByUid': currentUser?.uid ?? '',
          'status': _isEditMode ? (widget.existingData!['status'] ?? 'scheduled') : 'scheduled',
        };

        // Add assignment fields if a driver is selected
        if (_selectedDriverUid != null && _selectedDriverUid!.isNotEmpty) {
          donationData['assignedToUid'] = _selectedDriverUid;
          donationData['assignedToName'] = _selectedDriverName ?? '';
        }

        if (_isEditMode && widget.donationId != null) {
          // Update existing donation
          await FirebaseFirestore.instance
              .collection('donations')
              .doc(widget.donationId)
              .update(donationData);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Donation updated successfully!'),
                backgroundColor: Colors.green,
              ),
            );
            widget.onSubmitSuccess();
          }
        } else {
          // Create new donation
          donationData['createdAt'] = FieldValue.serverTimestamp();
          donationData['timestamp'] = FieldValue.serverTimestamp();
          
          await FirebaseFirestore.instance.collection('donations').add(donationData);

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Donation recorded successfully!'),
                backgroundColor: Colors.green,
              ),
            );

            // Clear the form only in create mode
            _formKey.currentState!.reset();
            _firstNameController.clear();
            _lastNameController.clear();
            _organizationController.clear();
            _phoneController.clear();
            _emailController.clear();
            _descriptionController.clear();
            _weightController.clear();
            _locationController.clear();
            setState(() {
              _selectedFoodType = null;
              _numberOfBoxes = 1;
              _selectedPickupDate = null;
              _selectedDriverUid = null;
              _selectedDriverName = null;
            });

            widget.onSubmitSuccess();
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorHandler.getOperationErrorMessage('save_donation', e)),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isSubmitting = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isCompleted 
            ? 'Donation Details (Read Only)' 
            : (_isEditMode ? 'Edit Donation' : 'New Donation')),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Donor Information',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _firstNameController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'First Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter first name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _lastNameController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Last Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter last name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _organizationController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Organization Name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.business),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter organization name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.phone),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emailController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter email';
                  }
                  if (!value.contains('@')) {
                    return 'Please enter a valid email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              const Text(
                'Donation Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Food Type',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.restaurant),
                ),
                value: _selectedFoodType,
                items: _foodTypes.map((String type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: _isCompleted ? null : (String? newValue) {
                  setState(() {
                    _selectedFoodType = newValue;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please select a food type';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _weightController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Weight (kg)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.scale),
                  suffixText: 'kg',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter weight';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Please enter a valid number';
                  }
                  if (double.parse(value) <= 0) {
                    return 'Weight must be greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // Number of Boxes Counter
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(Icons.inventory_2, color: Colors.grey[800]),
                    const SizedBox(width: 12),
                    const Text(
                      'Number of Boxes:',
                      style: TextStyle(fontSize: 16),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _isCompleted ? null : _decrementBoxes,
                      icon: const Icon(Icons.remove_circle_outline),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$_numberOfBoxes',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isCompleted ? null : _incrementBoxes,
                      icon: const Icon(Icons.add_circle_outline),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _descriptionController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a description';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              const Text(
                'Assignment',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Driver Assignment Dropdown
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('role', isEqualTo: 'driver')
                  .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LinearProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            ErrorHandler.getOperationErrorMessage('load_data', snapshot.error),
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Assign Pickup To',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                            helperText: 'Unable to load drivers. Please check Firestore permissions.',
                          ),
                          value: _selectedDriverUid ?? '',
                          items: [
                            DropdownMenuItem<String>(
                              value: '',
                              child: Text('Unassigned'),
                            ),
                          ],
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedDriverUid = newValue;
                              _selectedDriverName = '';
                            });
                          },
                        ),
                      ],
                    );
                  }

                  List<Map<String, String>> drivers = [
                    {'uid': '', 'name': 'Unassigned'}
                  ];

                  if (snapshot.hasData) {
                    for (var doc in snapshot.data!.docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      drivers.add({
                        'uid': doc.id,
                        'name': data['fullName'] ?? data['email'] ?? 'Unknown'
                      });
                    }
                  }

                  // Get list of valid driver UIDs
                  final validDriverUids = drivers.map((d) => d['uid'] ?? '').toList();
                  
                  // Only set value if it exists in the items list
                  // This prevents assertion error when _selectedDriverUid doesn't match any item
                  final selectedValue = (_selectedDriverUid != null && validDriverUids.contains(_selectedDriverUid))
                      ? _selectedDriverUid
                      : (validDriverUids.isNotEmpty ? validDriverUids.first : null);

                  return DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Assign Pickup To',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.person),
                      helperText: drivers.length > 1
                          ? 'Select a driver/volunteer for this pickup'
                          : 'No drivers available. Please create driver accounts first.',
                    ),
                    value: selectedValue,
                    items: drivers.map((driver) {
                      return DropdownMenuItem<String>(
                        value: driver['uid'] ?? '',
                        child: Text(driver['name'] ?? 'Unknown'),
                      );
                    }).toList(),
                    onChanged: _isCompleted ? null : (String? newValue) {
                      setState(() {
                        _selectedDriverUid = newValue;
                        final selectedDriver = drivers.firstWhere(
                          (d) => d['uid'] == newValue,
                          orElse: () => {'uid': '', 'name': ''},
                        );
                        _selectedDriverName = selectedDriver['name'] ?? '';
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 24),

              const Text(
                'Pickup Information',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),

              // Pickup Date Selector
              InkWell(
                onTap: _isCompleted ? null : () => _selectPickupDate(context),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Pickup Date',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(
                    _selectedPickupDate == null
                        ? 'Select date'
                        : '${_selectedPickupDate!.day}/${_selectedPickupDate!.month}/${_selectedPickupDate!.year}',
                    style: TextStyle(
                      color: _selectedPickupDate == null ? Colors.grey : Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _locationController,
                readOnly: _isCompleted,
                decoration: const InputDecoration(
                  labelText: 'Pickup Location/Address',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter pickup location';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: (_isSubmitting || _isCompleted) ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _isCompleted 
                          ? 'Donation Completed (Read Only)'
                          : (_isEditMode ? 'Update Donation' : 'Submit Donation'),
                      style: const TextStyle(fontSize: 16),
                    ),
              ),
              if (_isCompleted) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'This donation has been completed and cannot be edited.',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}