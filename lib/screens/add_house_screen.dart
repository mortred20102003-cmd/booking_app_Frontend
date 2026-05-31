import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'location_picker_screen.dart';
import '../services/image_picker_service.dart';
// Remove: import 'package:image_picker/image_picker.dart';
class AddHouseScreen extends StatefulWidget {
  const AddHouseScreen({super.key});

  @override
  State<AddHouseScreen> createState() => _AddHouseScreenState();
}

class _AddHouseScreenState extends State<AddHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers for form fields
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _bedsController = TextEditingController();
  
  // Dropdown/Radio values
  String _genderAllowed = 'any';
  bool _wifiAvailable = false;
  bool _isAvailable = true;
  
  // Location
  LatLng? _selectedLocation;
  
  // Images
  List<File> _selectedImages = [];
  bool _isUploading = false;
  final int _maxImages = 8;
  late ImagePickerService _imageService;
  
  final supabase = Supabase.instance.client;
  
  @override
  void initState() {
    super.initState();
    _imageService = ImagePickerService();
  }
  
  Future<void> _pickImages() async {
    if (_selectedImages.length >= _maxImages) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 8 photos allowed'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    final images = await _imageService.pickMultipleImages(
      maxCount: _maxImages - _selectedImages.length,
    );
    
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images);
      });
    }
  }
  
  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }
  
  Future<void> _uploadImages(int houseId) async {
    final token = supabase.auth.currentSession?.accessToken;
    
    for (int i = 0; i < _selectedImages.length; i++) {
      final image = _selectedImages[i];
      
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('http://127.0.0.1:8000/boarding-houses/$houseId/upload-image'),
      );
      
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          image.path,
          filename: 'house_image_${DateTime.now().millisecondsSinceEpoch}_$i.jpg',
        ),
      );
      
      try {
        var response = await request.send();
        if (response.statusCode == 200) {
          print('Image ${i + 1} uploaded successfully');
        } else {
          var responseBody = await response.stream.bytesToString();
          print('Failed to upload image ${i + 1}: $responseBody');
        }
      } catch (e) {
        print('Error uploading image ${i + 1}: $e');
      }
    }
  }
  
  Future<void> _submitHouse() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }
    
    // Validate location
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select location on map'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }
    
    // Check if logged in
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login first'),
          backgroundColor: Colors.red,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    setState(() {
      _isUploading = true;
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
        'latitude': _selectedLocation!.latitude,
        'longitude': _selectedLocation!.longitude,
      };
      
      final response = await http.post(
        Uri.parse('http://127.0.0.1:8000/boarding-houses/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(houseData),
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final houseId = jsonDecode(response.body)['id'];
        
        // Upload images if any
        if (_selectedImages.isNotEmpty) {
          await _uploadImages(houseId);
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✅ Boarding house added with ${_selectedImages.length} photos!'),
              backgroundColor: Colors.green,
            ),
          );
          
          // Clear form
          _nameController.clear();
          _descriptionController.clear();
          _priceController.clear();
          _bedsController.clear();
          setState(() {
            _selectedLocation = null;
            _genderAllowed = 'any';
            _wifiAvailable = false;
            _isAvailable = true;
            _selectedImages.clear();
          });
          
          // Go back after 2 seconds
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) {
              Navigator.pop(context);
            }
          });
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.body}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connection error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Boarding House'),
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
            
            // Description (min 10 characters - FIXED)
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
                if (value.length < 10) {  // ✅ Changed from 20 to 10
                  return 'Description must be at least 10 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // Price (Peso sign - FIXED)
            TextFormField(
              controller: _priceController,
              decoration: const InputDecoration(
                labelText: 'Price per month (₱) *',  // ✅ Changed $ to ₱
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
                      'Location *',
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
                      icon: const Icon(Icons.map),
                      label: Text(
                        _selectedLocation == null
                            ? 'Select Location on Map'
                            : 'Location Selected: ${_selectedLocation!.latitude.toStringAsFixed(4)}, ${_selectedLocation!.longitude.toStringAsFixed(4)}',
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                    if (_selectedLocation == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Please pin your boarding house location on the map',
                          style: TextStyle(color: Colors.red, fontSize: 12),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // ✅ IMAGE PICKER SECTION (ADD THIS)
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '📸 Photos (${_selectedImages.length}/$_maxImages)',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (_selectedImages.length < _maxImages)
                          TextButton.icon(
                            onPressed: _pickImages,
                            icon: const Icon(Icons.add_photo_alternate),
                            label: const Text('Add Photos'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_selectedImages.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'No photos selected. Add up to 8 photos of your boarding house.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 1,
                        ),
                        itemCount: _selectedImages.length,
                        itemBuilder: (context, index) {
                          return Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  _selectedImages[index],
                                  width: double.infinity,
                                  height: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.red,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(Icons.close, size: 12, color: Colors.white),
                                    onPressed: () => _removeImage(index),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 8),
                    Text(
                      '⚠️ Max file size: 200KB per image',
                      style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            // Submit Button
            ElevatedButton(
              onPressed: _isUploading ? null : _submitHouse,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isUploading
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
                        Text('Uploading...'),
                      ],
                    )
                  : const Text('SUBMIT HOUSE', style: TextStyle(fontSize: 16)),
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