class FilterModel {
  double? minPrice;
  double? maxPrice;
  int? minBeds;
  int? maxBeds;
  String? genderAllowed;
  bool? wifiAvailable;
  bool? isAvailable;
  String? searchQuery;
  
  FilterModel({
    this.minPrice,
    this.maxPrice,
    this.minBeds,
    this.maxBeds,
    this.genderAllowed,
    this.wifiAvailable,
    this.isAvailable,
    this.searchQuery,
  });
  
  bool get isApplied {
    return minPrice != null ||
        maxPrice != null ||
        minBeds != null ||
        maxBeds != null ||
        (genderAllowed != null && genderAllowed != 'any') ||
        wifiAvailable == true ||
        isAvailable == true ||
        (searchQuery != null && searchQuery!.isNotEmpty);
  }
  
  void clear() {
    minPrice = null;
    maxPrice = null;
    minBeds = null;
    maxBeds = null;
    genderAllowed = null;
    wifiAvailable = null;
    isAvailable = null;
    searchQuery = null;
  }
}