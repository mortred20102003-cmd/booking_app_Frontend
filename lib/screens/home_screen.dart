import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'add_house_screen.dart';
import 'room_detail_screen.dart';
import 'my_listings_screen.dart';
import 'favorites_screen.dart';
import 'recently_viewed_screen.dart';
import 'messages_screen.dart';
import 'contact_settings_screen.dart';
import 'filter_bottom_sheet.dart';
import '../services/favorite_service.dart';
import '../models/filter_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final supabase = Supabase.instance.client;
  int _selectedIndex = 0;
  
  // House listing variables
  List<dynamic> _houses = [];
  bool _isLoading = true;
  String _errorMessage = '';
  
  // Search and filter
  String _searchQuery = '';
  FilterModel _filters = FilterModel();
  
  // Favorites
  final FavoriteService _favoriteService = FavoriteService();
  final Map<int, bool> _favoriteStatus = {};
  
  @override
  void initState() {
    super.initState();
    _fetchHouses();
  }
  
  Future<void> _fetchHouses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    
    try {
      // Build URL with filters
      String url = 'https://booking-app-backend-abdm.onrender.com/boarding-houses/';
      final params = <String, String>{};
      
      // Add search query
      if (_searchQuery.isNotEmpty) {
        params['search'] = _searchQuery;
      }
      
      // Add price filters
      if (_filters.minPrice != null && _filters.minPrice! > 0) {
        params['min_price'] = _filters.minPrice!.toString();
      }
      if (_filters.maxPrice != null && _filters.maxPrice! < 50000) {
        params['max_price'] = _filters.maxPrice!.toString();
      }
      
      // Add beds filters
      if (_filters.minBeds != null && _filters.minBeds! > 1) {
        params['min_beds'] = _filters.minBeds!.toString();
      }
      if (_filters.maxBeds != null && _filters.maxBeds! < 10) {
        params['max_beds'] = _filters.maxBeds!.toString();
      }
      
      // Add gender filter
      if (_filters.genderAllowed != null && _filters.genderAllowed != 'any') {
        params['gender'] = _filters.genderAllowed!;
      }
      
      // Add amenities filters
      if (_filters.wifiAvailable == true) {
        params['wifi'] = 'true';
      }
      if (_filters.isAvailable == true) {
        params['available'] = 'true';
      }
      
      if (params.isNotEmpty) {
        url += '?${params.entries.map((e) => '${e.key}=${e.value}').join('&')}';
      }
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _houses = data;
          _isLoading = false;
        });
        
        if (isLoggedIn) {
          for (var house in data) {
            _checkFavoriteStatus(house['id']);
          }
        }
      } else {
        setState(() {
          _errorMessage = 'Failed to load houses';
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
  
  Future<void> _checkFavoriteStatus(int houseId) async {
    if (!isLoggedIn) return;
    
    final isFav = await _favoriteService.isFavorited(houseId);
    setState(() {
      _favoriteStatus[houseId] = isFav;
    });
  }
  
  Future<void> _toggleFavorite(int houseId) async {
    if (!isLoggedIn) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login to save favorites'),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.pushNamed(context, '/login');
      return;
    }
    
    final currentStatus = _favoriteStatus[houseId] ?? false;
    
    setState(() {
      _favoriteStatus[houseId] = !currentStatus;
    });
    
    bool success;
    if (currentStatus) {
      success = await _favoriteService.removeFavorite(houseId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from favorites'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } else {
      success = await _favoriteService.addFavorite(houseId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added to favorites'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
    
    if (!success) {
      setState(() {
        _favoriteStatus[houseId] = currentStatus;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to save favorite')),
      );
    }
  }
  
  Future<void> _openFilterSheet() async {
    final result = await showModalBottomSheet<FilterModel>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => FilterBottomSheet(
        currentFilters: _filters,
        onApply: (newFilters) {
          setState(() {
            _filters = newFilters;
          });
          _fetchHouses();
        },
      ),
    );
  }
  
  String _formatRating(dynamic rating) {
    if (rating == null) return '0.0';
    if (rating is double) return rating.toStringAsFixed(1);
    if (rating is int) return rating.toStringAsFixed(1);
    if (rating is String) {
      double? parsed = double.tryParse(rating);
      return parsed != null ? parsed.toStringAsFixed(1) : '0.0';
    }
    return '0.0';
  }
  
  List<dynamic> get _filteredHouses {
    return _houses;
  }
  
  bool get isLoggedIn => supabase.auth.currentUser != null;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Room Finder'),
        backgroundColor: Colors.green,
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _filters.isApplied,
              child: const Icon(Icons.filter_list),
            ),
            onPressed: _openFilterSheet,
          ),
          if (isLoggedIn)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await supabase.auth.signOut();
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Logged out')),
                );
              },
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(140),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                    _fetchHouses();
                  },
                  decoration: InputDecoration(
                    hintText: '🔍 Search by house name or location...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _searchQuery = '';
                              });
                              _fetchHouses();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (_filters.isApplied)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (_filters.minPrice != null || _filters.maxPrice != null)
                            Chip(
                              label: Text(
                                '₱${_filters.minPrice?.round() ?? 0} - ₱${_filters.maxPrice?.round() ?? 50000}',
                              ),
                              onDeleted: () {
                                setState(() {
                                  _filters.minPrice = null;
                                  _filters.maxPrice = null;
                                });
                                _fetchHouses();
                              },
                            ),
                          if (_filters.minBeds != null || _filters.maxBeds != null)
                            Chip(
                              label: Text(
                                '${_filters.minBeds ?? 1}-${_filters.maxBeds ?? 10} beds',
                              ),
                              onDeleted: () {
                                setState(() {
                                  _filters.minBeds = null;
                                  _filters.maxBeds = null;
                                });
                                _fetchHouses();
                              },
                            ),
                          if (_filters.genderAllowed != null && _filters.genderAllowed != 'any')
                            Chip(
                              label: Text(_filters.genderAllowed == 'male' ? 'Male Only' : 'Female Only'),
                              onDeleted: () {
                                setState(() {
                                  _filters.genderAllowed = null;
                                });
                                _fetchHouses();
                              },
                            ),
                          if (_filters.wifiAvailable == true)
                            Chip(
                              label: const Text('WiFi'),
                              onDeleted: () {
                                setState(() {
                                  _filters.wifiAvailable = null;
                                });
                                _fetchHouses();
                              },
                            ),
                          if (_filters.isAvailable == true)
                            Chip(
                              label: const Text('Available Now'),
                              onDeleted: () {
                                setState(() {
                                  _filters.isAvailable = null;
                                });
                                _fetchHouses();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text('💰 Quick Price: '),
                      _buildQuickPriceChip(null, 'All'),
                      _buildQuickPriceChip(5000, '₱5k'),
                      _buildQuickPriceChip(10000, '₱10k'),
                      _buildQuickPriceChip(15000, '₱15k'),
                      _buildQuickPriceChip(20000, '₱20k'),
                      _buildQuickPriceChip(30000, '₱30k+'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite_border),
            label: 'Favorites',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_location),
            label: 'Add House',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuickPriceChip(double? price, String label) {
    final isSelected = _filters.maxPrice == price;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            if (selected) {
              _filters.maxPrice = price;
              _filters.minPrice = null;
            } else {
              _filters.maxPrice = null;
            }
          });
          _fetchHouses();
        },
        backgroundColor: Colors.grey[200],
        selectedColor: Colors.green[100],
        checkmarkColor: Colors.green,
      ),
    );
  }
  
  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return const FavoritesScreen();
      case 2:
        return _buildAddHouseTab();
      case 3:
        return _buildProfileTab();
      default:
        return _buildHomeTab();
    }
  }
  
  Widget _buildHomeTab() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading houses...'),
          ],
        ),
      );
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
              onPressed: _fetchHouses,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    
    if (_filteredHouses.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.house_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty || _filters.isApplied
                  ? 'No houses match your filters'
                  : 'No boarding houses yet',
              style: const TextStyle(fontSize: 16),
            ),
            if (_searchQuery.isNotEmpty || _filters.isApplied)
              TextButton(
                onPressed: () {
                  setState(() {
                    _searchQuery = '';
                    _filters.clear();
                  });
                  _fetchHouses();
                },
                child: const Text('Clear all filters'),
              ),
          ],
        ),
      );
    }
    
    return RefreshIndicator(
      onRefresh: _fetchHouses,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _filteredHouses.length,
        itemBuilder: (context, index) {
          final house = _filteredHouses[index];
          return _buildHouseCard(house);
        },
      ),
    );
  }
  
  Widget _buildHouseCard(dynamic house) {
    final name = house['name'] ?? 'No name';
    final price = house['price'] ?? 0;
    final rating = house['average_rating'] ?? 0.0;
    final reviewCount = house['review_count'] ?? 0;
    final address = house['address'] ?? 'Location not specified';
    final houseId = house['id'];
    final isFavorited = _favoriteStatus[houseId] ?? false;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RoomDetailScreen(houseId: houseId),
            ),
          );
          _fetchHouses();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.house, size: 40, color: Colors.grey),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.star, size: 16, color: Colors.amber),
                            const SizedBox(width: 4),
                            Text(
                              _formatRating(rating),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (reviewCount > 0)
                              Text(
                                ' ($reviewCount)',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₱${price.toStringAsFixed(0)}/month',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      isFavorited ? Icons.favorite : Icons.favorite_border,
                      color: isFavorited ? Colors.red : Colors.grey,
                      size: 24,
                    ),
                    onPressed: () => _toggleFavorite(houseId),
                    tooltip: isFavorited ? 'Remove from favorites' : 'Save to favorites',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      address,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    icon: const Icon(Icons.share, size: 20),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share feature coming soon')),
                      );
                    },
                    tooltip: 'Share',
                  ),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RoomDetailScreen(houseId: houseId),
                        ),
                      );
                      _fetchHouses();
                    },
                    icon: const Icon(Icons.visibility, size: 16),
                    label: const Text('View'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12),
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
  
  Widget _buildAddHouseTab() {
    if (!isLoggedIn) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Login to add your boarding house',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await Navigator.pushNamed(context, '/login');
                setState(() {});
              },
              child: const Text('Go to Login'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushNamed(context, '/signup');
              },
              child: const Text('Create an account'),
            ),
          ],
        ),
      );
    }
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Add Your Boarding House',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          const Text('List your property and reach more tenants'),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddHouseScreen()),
              );
            },
            icon: const Icon(Icons.add_home),
            label: const Text('Start Adding House', style: TextStyle(fontSize: 16)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildProfileTab() {
    if (!isLoggedIn) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_outline, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'Login to view your profile',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await Navigator.pushNamed(context, '/login');
                setState(() {});
              },
              child: const Text('Login'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pushNamed(context, '/signup');
              },
              child: const Text('Create an account'),
            ),
          ],
        ),
      );
    }
    
    final user = supabase.auth.currentUser!;
    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          const CircleAvatar(
            radius: 50,
            child: Icon(Icons.person, size: 50),
          ),
          const SizedBox(height: 16),
          Text(
            user.email ?? 'No email',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Member since: Coming soon'),
          const SizedBox(height: 24),
          
          // Menu items
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.message, color: Colors.blue),
              title: const Text('Messages'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MessagesScreen()),
                );
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.contact_phone, color: Colors.orange),
              title: const Text('My Contact Info'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ContactSettingsScreen()),
                );
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.history, color: Colors.blue),
              title: const Text('Recently Viewed'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RecentlyViewedScreen()),
                );
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.favorite, color: Colors.red),
              title: const Text('My Favorites'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const FavoritesScreen()),
                );
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.house, color: Colors.green),
              title: const Text('My Listings'),
              trailing: const Icon(Icons.arrow_forward),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MyListingsScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}