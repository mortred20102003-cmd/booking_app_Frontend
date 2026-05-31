import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'location_picker_screen.dart';

class EditHouseScreen extends StatefulWidget {
  final int houseId;
  final Map<String, dynamic> houseData;
  
  const EditHouseScreen({
    super.key,
    required this.houseId,
    required this.houseData,
  });

  @override
  State<EditHouseScreen> createState() => _EditHouseScreenState();
}

class _EditHouseScreenState extends State<EditHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _priceController;
  late TextEditingController _bedsController;
  
  late String _genderAllowed;
  late bool _wifiAvailable;
  late bool _isAvailable;
  late LatLng? _selectedLocation;
  
  bool _isSaving = false;
  final supabase = Supabase.instance.client;
  
  @override
  void initState() {
    super.initState();
    
    _nameController = TextEditingController(text: widget.houseData['name'] ?? '');
    _descriptionController = TextEditingController(text: widget.houseData['description'] ?? '');
    _priceController = TextEditingController(text: widget.houseData['price']?.toString() ?? '');
    _bedsController = TextEditingController(text: widget.houseData['beds']?.toString() ?? '1');
    
    _genderAllowed = widget.houseData['gender_allowed'] ?? 'any';
    _wifiAvailable = widget.houseData['wifi_available'] ?? false;
    _isAvailable = widget.houseData['is_available'] ?? true;
    
    if (widget.houseData['latitude'] != null && widget.houseData['longitude'] != null) {
      _selectedLocation = LatLng(
        widget.houseData['latitude'],
        widget.houseData['longitude'],
      );
    } else {
      _selectedLocation = null;
    }
  }
  
  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final token = supabase.auth.currentSession?.accessToken;
      
      final houseData = {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'beds': int.parse(_bedsController.text.trim()),
        'gender_allowed': _genderAllowed,
        'wifi_available': _wifiAvailable,
        'is_available': _isAvailable,
        'latitude': _selectedLocation?.latitude ?? widget.houseData['latitude'],
        'longitude': _selectedLocation?.longitude ?? widget.houseData['longitude'],
      };
      
      final response = await http.put(
        Uri.parse('https://booking-app-backend-abdm.onrender.com/boarding-houses/${widget.houseId}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(houseData),
      );
      
      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ House updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isSaving = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Boarding House'),
        backgroundColor: Colors.green,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // House Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'House Name *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.home),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter house name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.description),
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter description';
                }
                if (value.length < 10) {
                  return 'Description must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Price
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price per month (₱) *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter price';
                }
                if (double.tryParse(value) == null) {
                  return 'Please enter a valid number';
                }
                if (double.parse(value) <= 0) {
                  return 'Price must be greater than 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Number of Beds
            TextFormField(
              controller: _bedsController,
              decoration: const InputDecoration(
                labelText: 'Number of Beds *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.bed),
              ),
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter number of beds';
                }
                if (int.tryParse(value) == null) {
                  return 'Please enter a valid number';
                }
                if (int.parse(value) <= 0) {
                  return 'Must have at least 1 bed';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Gender Allowed
            const Text(
              'Gender Allowed *',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    title: const Text('Any'),
                    leading: Radio<String>(
                      value: 'any',
                      groupValue: _genderAllowed,
                      onChanged: (value) {
                        setState(() {
                          _genderAllowed = value!;
                        });
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: ListTile(
                    title: const Text('Male'),
                    leading: Radio<String>(
                      value: 'male',
                      groupValue: _genderAllowed,
                      onChanged: (value) {
                        setState(() {
                          _genderAllowed = value!;
                        });
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: ListTile(
                    title: const Text('Female'),
                    leading: Radio<String>(
                      value: 'female',
                      groupValue: _genderAllowed,
                      onChanged: (value) {
                        setState(() {
                          _genderAllowed = value!;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // WiFi Available
            SwitchListTile(
              title: const Text('WiFi Available'),
              value: _wifiAvailable,
              onChanged: (value) {
                setState(() {
                  _wifiAvailable = value;
                });
              },
              secondary: const Icon(Icons.wifi),
            ),
            
            // Is Available
            SwitchListTile(
              title: const Text('Currently Available for Rent'),
              value: _isAvailable,
              onChanged: (value) {
                setState(() {
                  _isAvailable = value;
                });
              },
              secondary: const Icon(Icons.check_circle),
            ),
            const SizedBox(height: 16),
            
            // Location Picker
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Location',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LocationPickerScreen(),
                          ),
                        );
                        if (result != null) {
                          setState(() {
                            _selectedLocation = result as LatLng;
                          });
                        }
                      },
                      icon: const Icon(Icons.edit_location),
                      label: Text(
                        _selectedLocation == null
                            ? 'Update Location on Map'
                            : 'Location Updated: ${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Save Button
            ElevatedButton(
              onPressed: _isSaving ? null : _saveChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isSaving
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 10),
                        Text('Saving...'),
                      ],
                    )
                  : const Text('SAVE CHANGES', style: TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _bedsController.dispose();
    super.dispose();
  }
}