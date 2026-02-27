import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'utils/error_handler.dart';

/// Page for drivers to complete pickup with GPS verification (US03)
class CompletePickupPage extends StatefulWidget {
  final String donationId;
  final Map<String, dynamic> donationData;

  const CompletePickupPage({
    super.key,
    required this.donationId,
    required this.donationData,
  });

  @override
  State<CompletePickupPage> createState() => _CompletePickupPageState();
}

class _CompletePickupPageState extends State<CompletePickupPage> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _notesController = TextEditingController();
  final _locationController = TextEditingController();

  int _numberOfBoxes = 1;
  bool _isLoading = false;
  bool _isGettingLocation = false;
  double? _currentLat;
  double? _currentLng;
  String? _locationError;

  DateTime? _pickupDate;

  @override
  void initState() {
    super.initState();
    final existingWeight = widget.donationData['weightKg'];
    if (existingWeight != null) {
      _weightController.text = existingWeight.toString();
    }
    _numberOfBoxes = widget.donationData['numberOfBoxes'] ?? 1;
    
    // Get pickup date from donation data
    final pickupDateTimestamp = widget.donationData['pickupDate'] as Timestamp?;
    if (pickupDateTimestamp != null) {
      _pickupDate = pickupDateTimestamp.toDate();
    }
    
    // Automatically get location on load
    _getCurrentLocation();
  }
  
  // Check if pickup date has arrived (current date >= pickup date)
  bool get _canCompletePickup {
    if (_pickupDate == null) return true; // Allow if no pickup date set
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final pickupDateOnly = DateTime(_pickupDate!.year, _pickupDate!.month, _pickupDate!.day);
    return today.isAfter(pickupDateOnly) || today.isAtSameMomentAs(pickupDateOnly);
  }

  @override
  void dispose() {
    _weightController.dispose();
    _notesController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isGettingLocation = true;
      _locationError = null;
    });

    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        setState(() {
          _isGettingLocation = false;
        });
        return;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationError = 'Location permissions are denied.';
            _isGettingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationError = 'Location permissions are permanently denied. Please enable in settings.';
          _isGettingLocation = false;
        });
        return;
      }

      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Convert coordinates to address string
      List<Placemark> placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);

      Placemark place = placemarks[0];

      String address =
          "${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}";

      setState(() {
        _currentLat = position.latitude;
        _currentLng = position.longitude;
        _locationController.text = address;
        _locationError = null;
        _isGettingLocation = false;
      });
    } catch (e) {
      setState(() {
        _locationError = ErrorHandler.getErrorMessage(e);
        _isGettingLocation = false;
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

  Future<void> _completePickup() async {
    // Check if pickup date has arrived
    if (!_canCompletePickup) {
      String pickupDateStr = 'N/A';
      if (_pickupDate != null) {
        pickupDateStr = '${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cannot complete pickup before the assigned pickup date ($pickupDateStr). '
            'Please complete this pickup on or after the scheduled date.',
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      // GPS is recommended but not strictly required if location text is provided
      // Only warn if both location text and GPS are missing
      final location = _locationController.text.trim();
      if (location.isEmpty && (_currentLat == null || _currentLng == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a location or tap to auto-detect GPS location'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      
      // If GPS not captured, warn but allow submission with manual location
      if (_currentLat == null || _currentLng == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Warning: GPS coordinates not captured. Location will be saved as text only.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser == null) {
          throw Exception('Not authenticated');
        }

        final weight = double.tryParse(_weightController.text);
        final notes = _notesController.text.trim();
        final location = _locationController.text.trim();

        await FirebaseFirestore.instance
            .collection('donations')
            .doc(widget.donationId)
            .update({
          'status': 'completed',
          'weightKg': weight,
          'numberOfBoxes': _numberOfBoxes,
          'location': location.isNotEmpty ? location : widget.donationData['location'],
          'pickupLat': _currentLat,
          'pickupLng': _currentLng,
          'completedAt': FieldValue.serverTimestamp(),
          'completedByUid': currentUser.uid,
          if (notes.isNotEmpty) 'driverNotes': notes,
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pickup completed successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ErrorHandler.getOperationErrorMessage('complete_pickup', e)),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.donationData['firstName'] ?? '';
    final lastName = widget.donationData['lastName'] ?? '';
    final organization = widget.donationData['organizationName'] ?? '';
    final foodType = widget.donationData['foodType'] ?? '';
    final location = widget.donationData['location'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complete Pickup'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Card
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        organization.isNotEmpty ? organization : '$firstName $lastName',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Food Type: $foodType'),
                      Text('Location: $location'),
                      if (_pickupDate != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Pickup Date: ${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: _canCompletePickup ? Colors.green : Colors.orange,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Warning if pickup date hasn't arrived
              if (!_canCompletePickup && _pickupDate != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Pickup date has not arrived yet',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Scheduled pickup date: ${_pickupDate!.day}/${_pickupDate!.month}/${_pickupDate!.year}\n'
                              'You can only complete this pickup on or after the scheduled date.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              const SizedBox(height: 8),

              // GPS Location Section
              const Text(
                'GPS Verification (US03)',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationController,
                readOnly: false, // user can still type
                onTap: () async {
                  bool serviceEnabled;
                  LocationPermission permission;

                  // Check if location service is on
                  serviceEnabled = await Geolocator.isLocationServiceEnabled();
                  if (!serviceEnabled) {
                    await Geolocator.openLocationSettings();
                    return;
                  }

                  // Check permission
                  permission = await Geolocator.checkPermission();
                  if (permission == LocationPermission.denied) {
                    permission = await Geolocator.requestPermission();
                  }
                  if (permission == LocationPermission.deniedForever) {
                    return; // can't request permission anymore
                  }

                  // Get current GPS location
                  Position position = await Geolocator.getCurrentPosition(
                    desiredAccuracy: LocationAccuracy.high,
                  );

                  // Convert GPS → Address text
                  List<Placemark> placemarks = await placemarkFromCoordinates(
                    position.latitude,
                    position.longitude,
                  );

                  Placemark place = placemarks.first;

                  String address =
                      "${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}";

                  // Auto-fill the text field
                  setState(() {
                    _currentLat = position.latitude;
                    _currentLng = position.longitude;
                    _locationController.text = address;
                  });
                },
                decoration: const InputDecoration(
                  labelText: 'Pickup Location/Address',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_on),
                  helperText: 'Tap to auto-detect or type manually',
                ),
                maxLines: 2,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter pickup location';
                  }
                  // Location text is sufficient - GPS is optional but recommended
                  return null;
                },
              ),
              if (_locationError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _locationError!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _isGettingLocation ? null : _getCurrentLocation,
                icon: _isGettingLocation
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: Text(_isGettingLocation ? 'Getting location...' : 'Use Current Location'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _currentLat != null
                      ? Colors.green
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 24),

              // Final Details Section
              const Text(
                'Final Details',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _weightController,
                decoration: const InputDecoration(
                  labelText: 'Final Weight (kg)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.scale),
                  suffixText: 'kg',
                  helperText: 'Enter the actual weight of the donation',
                ),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter final weight';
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
              const SizedBox(height: 16),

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
                      'Final Number of Boxes:',
                      style: TextStyle(fontSize: 16),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _decrementBoxes,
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
                      onPressed: _incrementBoxes,
                      icon: const Icon(Icons.add_circle_outline),
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.note),
                  helperText: 'Any additional notes about the pickup',
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 32),

              // Submit Button
              ElevatedButton.icon(
                onPressed: (_isLoading || !_canCompletePickup) ? null : _completePickup,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle),
                label: Text(
                  _isLoading 
                      ? 'Completing...' 
                      : (!_canCompletePickup 
                          ? 'Pickup date not reached' 
                          : 'Complete Pickup'),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: _canCompletePickup ? Colors.green : Colors.grey,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

