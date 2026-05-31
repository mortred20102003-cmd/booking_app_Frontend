import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';
import 'location_picker_screen.dart';
import 'write_review_screen.dart';
import 'contact_landlord_sheet.dart';
import 'booking_screen.dart';
import '../services/review_service.dart';
import '../services/favorite_service.dart';
import '../services/recently_viewed_service.dart';

class RoomDetailScreen extends StatefulWidget {
  final int houseId;
  
  const RoomDetailScreen({super.key, required this.houseId});

  @override
  State<RoomDetailScreen> createState() => _RoomDetailScreenState();
}

class _RoomDetailScreenState extends State<RoomDetailScreen> {
  Map<String, dynamic>? _house;
  bool _isLoading = true;
  String _errorMessage = '';
  
  // Reviews
  List<Map<String, dynamic>> _reviews = [];
  bool _isLoadingReviews = true;
  late ReviewService _reviewService;
  
  // Favorite
  late FavoriteService _favoriteService;
  bool _isFavorited = false;
  
  // Recently Viewed
  late RecentlyViewedService _recentlyViewedService;
  
  final supabase = Supabase.instance.client;
  
  @override
  void initState() {
    super.initState();
    _reviewService = ReviewService();
    _favoriteService = FavoriteService();
    _recentlyViewedService = RecentlyViewedService();
    _fetchHouseDetails();
    _fetchReviews();
    _checkFavoriteStatus();
    _addToRecentlyViewed();
  }
  
  Future<void> _fetchHouseDetails() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    
    try {
      final response = await http.get(
        Uri.parse('https://booking-app-backend-abdm.onrender.com/boarding-houses/${widget.houseId}'),
      );
      
      if (response.statusCode == 200) {
        setState(() {
          _house = jsonDecode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load house details';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Connection error: $e';
        _isLoading = false;
      });
    }
  }
  
  Future<void> _fetchReviews() async {
    setState(() {
      _isLoadingReviews = true;
    });
    
    final reviews = await _reviewService.getReviews(widget.houseId);
    
    setState(() {
      _reviews = reviews;
      _isLoadingReviews = false;
    });
  }
  
  Future<void> _checkFavoriteStatus() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      final isFav = await _favoriteService.isFavorited(widget.houseId);
      setState(() {
        _isFavorited = isFav;
      });
    }
  }
  
  Future<void> _toggleFavorite() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to save favorites'),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    setState(() {
      _isFavorited = !_isFavorited;
    });
    
    bool success;
    if (_isFavorited) {
      success = await _favoriteService.addFavorite(widget.houseId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to favorites'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      success = await _favoriteService.removeFavorite(widget.houseId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from favorites'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
    
    if (!success) {
      setState(() {
        _isFavorited = !_isFavorited;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update favorites')),
      );
    }
  }
  
  Future<void> _addToRecentlyViewed() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      await _recentlyViewedService.addRecentlyViewed(widget.houseId);
    }
  }
  
  Future<void> _onReviewWritten() async {
    await _fetchReviews();
    await _fetchHouseDetails();
  }
  
  String _getRatingValue(dynamic rating) {
    if (rating == null) return '0.0';
    if (rating is double) return rating.toStringAsFixed(1);
    if (rating is int) return rating.toStringAsFixed(1);
    if (rating is String) {
      double? parsed = double.tryParse(rating);
      return parsed != null ? parsed.toStringAsFixed(1) : '0.0';
    }
    return '0.0';
  }
  
  String _getReviewCount(dynamic count) {
    if (count == null) return '0';
    if (count is int) return count.toString();
    if (count is String) return count;
    return '0';
  }
  
  void _bookNow() {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to book'),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingScreen(
          houseId: widget.houseId,
          houseName: _house!['name'] ?? 'This house',
          pricePerMonth: _house!['price'] ?? 0,
        ),
      ),
    ).then((_) => _fetchHouseDetails());
  }
  
  void _contactLandlord() {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to contact landlord'),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ContactLandlordSheet(
        landlordId: _house!['owner_id'],
        houseId: widget.houseId,
        houseName: _house!['name'] ?? 'This house',
        landlordName: 'Landlord',
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room Details'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: Icon(
              _isFavorited ? Icons.favorite : Icons.favorite_border,
              color: _isFavorited ? Colors.red : Colors.white,
            ),
            onPressed: _toggleFavorite,
            tooltip: _isFavorited ? 'Remove from favorites' : 'Save to favorites',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share feature coming soon')),
              );
            },
          ),
        ],
      ),
      body: _buildBody(),
    );
  }
  
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    
    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(_errorMessage),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                _fetchHouseDetails();
                _fetchReviews();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    
    if (_house == null) {
      return const Center(child: Text('House not found'));
    }
    
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image Gallery
          _buildImageGallery(),
          
          // Title and Price
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _house!['name'] ?? 'No name',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      _getRatingValue(_house!['average_rating']),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(${_getReviewCount(_house!['review_count'])} reviews)',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '₱${(_house!['price'] ?? 0).toStringAsFixed(0)}/month',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Room Details Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Room Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildDetailRow(Icons.bed, 'Beds', '${_house!['beds'] ?? 1} beds'),
                _buildDetailRow(Icons.wifi, 'WiFi', _house!['wifi_available'] == true ? 'Available' : 'Not Available'),
                _buildDetailRow(Icons.person, 'Gender Allowed', _getGenderText(_house!['gender_allowed'])),
                _buildDetailRow(Icons.check_circle, 'Availability', _house!['is_available'] == true ? 'Available Now' : 'Not Available'),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Description
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Description',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  _house!['description'] ?? 'No description available',
                  style: const TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Location
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Location',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.location_on, color: Colors.red[400]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Latitude: ${_house!['latitude']?.toStringAsFixed(6) ?? 'N/A'}\nLongitude: ${_house!['longitude']?.toStringAsFixed(6) ?? 'N/A'}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _showMap();
                    },
                    icon: const Icon(Icons.map),
                    label: const Text('View on Map'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Reviews Section
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Reviews',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: _writeReview,
                      icon: const Icon(Icons.rate_review, size: 16),
                      label: const Text('Write a Review'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_isLoadingReviews)
                  const Center(child: CircularProgressIndicator())
                else if (_reviews.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'No reviews yet. Be the first to review!',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _reviews.length > 3 ? 3 : _reviews.length,
                    itemBuilder: (context, index) {
                      final review = _reviews[index];
                      return _buildReviewCard(review);
                    },
                  ),
                if (_reviews.length > 3)
                  TextButton(
                    onPressed: _showAllReviews,
                    child: Text('See all ${_reviews.length} reviews'),
                  ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Action Buttons
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _bookNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Book Now', style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _contactLandlord,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Contact Landlord', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
        ],
      ),
    );
  }
  
  Widget _buildImageGallery() {
    return SizedBox(
      height: 300,
      child: PageView(
        children: [
          Container(
            color: Colors.grey[300],
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.house, size: 80, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('No photos available'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.green),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildReviewCard(Map<String, dynamic> review) {
    final rating = review['rating'] ?? 0;
    final comment = review['comment'] ?? 'No comment';
    final createdAt = review['created_at'] != null 
        ? DateTime.parse(review['created_at']).toString().substring(0, 10)
        : 'Recently';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.grey[50],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.green,
                  child: Icon(Icons.person, size: 16, color: Colors.white),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    review['user_name'] ?? 'Anonymous User',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  createdAt,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < rating ? Icons.star : Icons.star_border,
                  size: 16,
                  color: Colors.amber,
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              comment,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }
  
  String _getGenderText(String? gender) {
    switch (gender) {
      case 'male': return 'Male Only';
      case 'female': return 'Female Only';
      default: return 'Any Gender';
    }
  }
  
  void _showMap() {
    if (_house != null && _house!['latitude'] != null && _house!['longitude'] != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocationPickerScreen(
            initialLocation: LatLng(
              _house!['latitude'],
              _house!['longitude'],
            ),
            isViewOnly: true,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Location not available for this house')),
      );
    }
  }
  
  void _showAllReviews() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: const Center(
                  child: Text(
                    'All Reviews',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _reviews.length,
                  itemBuilder: (context, index) {
                    return _buildReviewCard(_reviews[index]);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  
  void _writeReview() {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to write a review'),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WriteReviewScreen(
          boardingHouseId: widget.houseId,
          houseName: _house!['name'] ?? 'This house',
        ),
      ),
    ).then((_) => _onReviewWritten());
  }
}