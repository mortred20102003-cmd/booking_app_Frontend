import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;
  final bool isViewOnly;
  
  const LocationPickerScreen({
    super.key,
    this.initialLocation,
    this.isViewOnly = false,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  LatLng? _selectedLocation;
  final MapController _mapController = MapController();
  
  // Default center (Manila)
  static const LatLng _defaultCenter = LatLng(14.5995, 120.9842);
  
  @override
  void initState() {
    super.initState();
    // If initial location is provided, use it
    if (widget.initialLocation != null) {
      _selectedLocation = widget.initialLocation;
      // Center map on the initial location after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(_selectedLocation!, 15);
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isViewOnly ? 'View Location' : 'Pin Your Boarding House'),
        centerTitle: true,
        backgroundColor: Colors.green,
      ),
      body: Column(
        children: [
          // Map
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _selectedLocation ?? _defaultCenter,
                initialZoom: 15,
                onTap: widget.isViewOnly ? null : (tapPosition, point) {
                  setState(() {
                    _selectedLocation = point;
                  });
                },
              ),
              children: [
                // Map tiles (OpenStreetMap - FREE)
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.room_finder_app',
                ),
                
                // Draggable pin marker
                if (_selectedLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation!,
                        width: 80,
                        height: 80,
                        child: const Icon(
                          Icons.location_pin,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          
          // Bottom buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              children: [
                // "Find Me" Button (only show if not view-only)
                if (!widget.isViewOnly)
                  ElevatedButton.icon(
                    onPressed: _getCurrentLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('📍 FIND ME'),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                
                if (!widget.isViewOnly) const SizedBox(height: 10),
                
                // Instruction text (only show if not view-only and no pin)
                if (!widget.isViewOnly && _selectedLocation == null)
                  const Text(
                    '👆 Tap on map to place pin, or click "FIND ME"',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                
                if (!widget.isViewOnly) const SizedBox(height: 10),
                
                // Confirm button (only shows when pin is placed and not view-only)
                if (!widget.isViewOnly && _selectedLocation != null)
                  ElevatedButton(
                    onPressed: () {
                      // Return coordinates to previous screen
                      Navigator.pop(context, _selectedLocation);
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('✓ CONFIRM LOCATION'),
                  ),
                
                // Close button (for view-only mode)
                if (widget.isViewOnly)
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text('CLOSE'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  // Get current location using GPS
  Future<void> _getCurrentLocation() async {
    // Check and request permission
    PermissionStatus status = await Permission.location.request();
    
    if (status.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location permission denied')),
      );
      return;
    }
    
    if (status.isPermanentlyDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location in settings')),
      );
      openAppSettings();
      return;
    }
    
    // Get current position
    try {
      Position position = await Geolocator.getCurrentPosition();
      
      setState(() {
        _selectedLocation = LatLng(position.latitude, position.longitude);
        _mapController.move(_selectedLocation!, 15);
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('📍 Location found! Drag pin to adjust if needed')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error getting location: $e')),
      );
    }
  }
}