import 'package:flutter/material.dart';
import '../models/filter_model.dart';

class FilterBottomSheet extends StatefulWidget {
  final FilterModel currentFilters;
  final Function(FilterModel) onApply;
  
  const FilterBottomSheet({
    super.key,
    required this.currentFilters,
    required this.onApply,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late FilterModel _tempFilters;
  
  // Price range
  RangeValues _priceRange = const RangeValues(0, 50000);
  
  // Beds range
  RangeValues _bedsRange = const RangeValues(1, 10);
  
  @override
  void initState() {
    super.initState();
    _tempFilters = FilterModel();
    _tempFilters.minPrice = widget.currentFilters.minPrice ?? 0;
    _tempFilters.maxPrice = widget.currentFilters.maxPrice ?? 50000;
    _tempFilters.minBeds = widget.currentFilters.minBeds ?? 1;
    _tempFilters.maxBeds = widget.currentFilters.maxBeds ?? 10;
    _tempFilters.genderAllowed = widget.currentFilters.genderAllowed;
    _tempFilters.wifiAvailable = widget.currentFilters.wifiAvailable;
    _tempFilters.isAvailable = widget.currentFilters.isAvailable;
    
    _priceRange = RangeValues(
      _tempFilters.minPrice?.toDouble() ?? 0,
      _tempFilters.maxPrice?.toDouble() ?? 50000,
    );
    _bedsRange = RangeValues(
      _tempFilters.minBeds?.toDouble() ?? 1,
      _tempFilters.maxBeds?.toDouble() ?? 10,
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Colors.green,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _tempFilters.clear();
                      _priceRange = const RangeValues(0, 50000);
                      _bedsRange = const RangeValues(1, 10);
                    });
                  },
                  child: const Text(
                    'Clear All',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          
          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Price Range
                  const Text(
                    '💰 Price Range (₱)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  RangeSlider(
                    values: _priceRange,
                    min: 0,
                    max: 50000,
                    divisions: 50,
                    labels: RangeLabels(
                      '₱${_priceRange.start.round()}',
                      '₱${_priceRange.end.round()}',
                    ),
                    onChanged: (values) {
                      setState(() {
                        _priceRange = values;
                        _tempFilters.minPrice = values.start;
                        _tempFilters.maxPrice = values.end;
                      });
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('₱${_priceRange.start.round()}'),
                      Text('₱${_priceRange.end.round()}'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Number of Beds
                  const Text(
                    '🛏️ Number of Beds',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  RangeSlider(
                    values: _bedsRange,
                    min: 1,
                    max: 10,
                    divisions: 9,
                    labels: RangeLabels(
                      '${_bedsRange.start.round()} bed${_bedsRange.start.round() > 1 ? 's' : ''}',
                      '${_bedsRange.end.round()} bed${_bedsRange.end.round() > 1 ? 's' : ''}',
                    ),
                    onChanged: (values) {
                      setState(() {
                        _bedsRange = values;
                        _tempFilters.minBeds = values.start.round();
                        _tempFilters.maxBeds = values.end.round();
                      });
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${_bedsRange.start.round()} beds'),
                      Text('${_bedsRange.end.round()} beds'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Gender Allowed
                  const Text(
                    '👥 Gender Allowed',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilterChip(
                          label: const Text('Any'),
                          selected: _tempFilters.genderAllowed == null || _tempFilters.genderAllowed == 'any',
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _tempFilters.genderAllowed = null;
                              }
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilterChip(
                          label: const Text('Male Only'),
                          selected: _tempFilters.genderAllowed == 'male',
                          onSelected: (selected) {
                            setState(() {
                              _tempFilters.genderAllowed = selected ? 'male' : null;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilterChip(
                          label: const Text('Female Only'),
                          selected: _tempFilters.genderAllowed == 'female',
                          onSelected: (selected) {
                            setState(() {
                              _tempFilters.genderAllowed = selected ? 'female' : null;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Amenities
                  const Text(
                    '📶 Amenities',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('WiFi Available'),
                        selected: _tempFilters.wifiAvailable == true,
                        onSelected: (selected) {
                          setState(() {
                            _tempFilters.wifiAvailable = selected ? true : null;
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Available Now'),
                        selected: _tempFilters.isAvailable == true,
                        onSelected: (selected) {
                          setState(() {
                            _tempFilters.isAvailable = selected ? true : null;
                          });
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          // Footer buttons
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey[300]!)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onApply(_tempFilters);
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}