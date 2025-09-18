import 'package:flutter/material.dart';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class LocationTrackingScreen extends StatefulWidget {
  // Simple constructor
  LocationTrackingScreen({Key? key}) : super(key: key);

  @override
  State<LocationTrackingScreen> createState() => _LocationTrackingScreenState();
}

class _LocationTrackingScreenState extends State<LocationTrackingScreen> {
  final MapController _mapController = MapController();
  TextEditingController _searchController = TextEditingController();
  String _currentLocation = '';
  bool _isLoading = false;
  bool _mapLoaded = false;
  bool _hasMapError = false;
  
  // Malaysia's center coordinates
  static const LatLng _malaysiaCenter = LatLng(3.140853, 101.693207); // KL coordinates
  static const double _defaultZoom = 10.0;
  
  // Marker for selected location
  List<Marker> _markers = [];
  LatLng _selectedPosition = _malaysiaCenter;

  @override
  void initState() {
    super.initState();
    // Don't initialize marker immediately - wait for user selection
    _markers = []; // Start with no markers
    
    // Mark map as loaded since OpenStreetMap doesn't need API key
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _mapLoaded = true;
          _hasMapError = false;
        });
      }
    });
  }
  
  // Method to move map to a specific position
  void _goToPosition(LatLng position) {
    if (_mapController.camera.zoom != 0) {
      _mapController.move(position, _defaultZoom);
    }
  }
  
  // Method to update marker on the map
  void _updateMarker(LatLng position) {
    setState(() {
      _markers = [
        Marker(
          width: 40.0,
          height: 40.0,
          point: position,
          child: Icon(
            Icons.location_on,
            color: Colors.red,
            size: 40,
          ),
        ),
      ];
    });
  }
  
  // Method to get address from location coordinates
  Future<void> _getAddressFromLatLng(LatLng position) async {
    setState(() {
      _isLoading = true;
      _selectedPosition = position;
    });
    
    try {
      // Using Nominatim OpenStreetMap API for reverse geocoding with more details
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=json&lat=${position.latitude}&lon=${position.longitude}&zoom=18&addressdetails=1'
        ),
        headers: {'Accept': 'application/json', 'User-Agent': 'Flutter App'},
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['address'] != null) {
          // Try to extract more detailed location information
          String city = data['address']['city'] ?? 
                        data['address']['town'] ?? 
                        data['address']['village'] ?? 
                        data['address']['hamlet'] ??
                        data['address']['suburb'] ?? 
                        data['address']['district'] ??
                        data['address']['county'] ??
                        '';
          
          String state = data['address']['state'] ?? '';
          String country = data['address']['country'] ?? '';
          String district = data['address']['district'] ?? '';
          String suburb = data['address']['suburb'] ?? '';
          
          // For debugging - print the full address data
          print("Address data: ${data['address']}");
          
          // Build location string with priority to more specific information
          String locationString = '';
          
          // Handle case where city is empty but we have district or suburb
          if (city.isEmpty && (district.isNotEmpty || suburb.isNotEmpty)) {
            city = district.isNotEmpty ? district : suburb;
          }
          
          // Make sure we have Malaysia locations
          if (country == 'Malaysia' || state.isNotEmpty) {
            if (city.isNotEmpty && state.isNotEmpty) {
              locationString = '$city, $state';
            } else if (state.isNotEmpty) {
              locationString = state;
            } else if (city.isNotEmpty) {
              locationString = '$city, Malaysia';
            } else {
              locationString = 'Unknown location in Malaysia';
            }
            
            setState(() {
              _currentLocation = locationString;
              _updateMarker(position);
            });
          } else {
            _showErrorSnackBar('Location not in Malaysia. Please select within Malaysia.');
          }
        } else {
          _showErrorSnackBar('Could not determine location details. Please try another spot.');
        }
      } else {
        _showErrorSnackBar('Error getting location information. Please try again.');
      }
    } catch (e) {
      print("Error in geocoding: $e");
      _showErrorSnackBar('Network error. Please check your connection and try again.');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  // Method to show error snackbar
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }
  
  // Method to handle searching for a location
  void _searchLocation(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Using OpenStreetMap Nominatim for geocoding (limited to Malaysia)
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&countrycodes=my&limit=1&addressdetails=1'
        ),
        headers: {'Accept': 'application/json', 'User-Agent': 'Flutter App'},
      );
      
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        
        if (data.isNotEmpty) {
          final result = data[0];
          final lat = double.parse(result['lat']);
          final lon = double.parse(result['lon']);
          
          LatLng position = LatLng(lat, lon);
          
          // Move camera to found location
          _goToPosition(position);
          
          // Get detailed address information
          await _getAddressFromLatLng(position);
        } else {
          _showErrorSnackBar('Location not found in Malaysia. Please try another search term.');
        }
      } else {
        _showErrorSnackBar('Error searching location. Please try again.');
      }
    } catch (e) {
      print("Error in search: $e");
      _showErrorSnackBar('Network error. Please check your connection and try again.');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Method to manually select a location when map is not working
  void _selectLocationManually(String location) {
    setState(() {
      _currentLocation = location;
    });
    
    // Close bottom sheet if open
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
    
    // If we have city and state in the format "City, State"
    if (location.contains(',')) {
      final parts = location.split(',');
      if (parts.length >= 2) {
        final city = parts[0].trim();
        final state = parts[1].trim();
        
        // Try to find this location on the map
        _searchSpecificLocation(city, state);
      }
    } else {
      // Just search for the single term location
      _searchLocation(location);
    }
  }
  
  // Method to search for a specific city and state
  void _searchSpecificLocation(String city, String state) async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Form a search query with city and state
      final searchQuery = "$city $state Malaysia";
      
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(searchQuery)}&countrycodes=my&limit=1&addressdetails=1'
        ),
        headers: {'Accept': 'application/json', 'User-Agent': 'Flutter App'},
      );
      
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        
        if (data.isNotEmpty) {
          final result = data[0];
          final lat = double.parse(result['lat']);
          final lon = double.parse(result['lon']);
          
          LatLng position = LatLng(lat, lon);
          
          // Move camera to found location and show marker
          _goToPosition(position);
          _updateMarker(position);
        }
      }
    } catch (e) {
      print("Error in specific location search: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  // Method to show a bottom sheet with location options
  void _showLocationOptionsSheet() {
    // Controller for search within the bottom sheet
    TextEditingController searchController = TextEditingController();
    // State variable for filtered locations
    String searchTerm = '';
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.4,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) => Column(
            children: [
              // Header with search bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 3,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle bar for dragging
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    
                    // Title and subtitle
                    Text(
                      'Select a Location',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF130160),
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Choose from common locations in Malaysia',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    
                    // Search bar for locations
                    SizedBox(height: 16),
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search within locations...',
                        prefixIcon: Icon(Icons.search, color: Colors.grey),
                        suffixIcon: searchTerm.isNotEmpty ? 
                          IconButton(
                            icon: Icon(Icons.clear),
                            onPressed: () {
                              searchController.clear();
                              setSheetState(() {
                                searchTerm = '';
                              });
                            },
                          ) : null,
                        filled: true,
                        fillColor: Colors.grey[100],
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(30),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (value) {
                        setSheetState(() {
                          searchTerm = value;
                        });
                      },
                    ),
                    
                    // Current location display for quick reference
                    if (_currentLocation.isNotEmpty)
                      Container(
                        margin: EdgeInsets.only(top: 12),
                        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Color(0xFFE8E1FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, size: 18, color: Color(0xFF130160)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Currently selected: $_currentLocation',
                                style: TextStyle(
                                  color: Color(0xFF130160),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    
                    // "Select from popular locations" label
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.star, size: 16, color: Colors.orange),
                        SizedBox(width: 8),
                        Text(
                          'Select from popular locations',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 8),
                    Divider(),
                  ],
                ),
              ),
              
              // Scrollable location list
              Expanded(
                child: searchTerm.isNotEmpty && _filterLocations(_getAllLocations(), searchTerm).isEmpty 
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off, size: 48, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No locations match "$searchTerm"',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(
                  controller: scrollController,
                  padding: EdgeInsets.all(16),
                  children: [
                    // Only show KL & Selangor section if the search matches or is empty
                    _buildFilteredLocationSection(
                      'Kuala Lumpur & Selangor', 
                      [
                        'Kuala Lumpur',
                        'Petaling Jaya, Selangor',
                        'Shah Alam, Selangor',
                        'Subang Jaya, Selangor',
                        'Klang, Selangor',
                        'Ampang, Selangor',
                        'Setapak, Kuala Lumpur',
                        'Cyberjaya, Selangor',
                        'Putrajaya',
                        'Kajang, Selangor',
                        'Damansara, Selangor',
                        'Cheras, Kuala Lumpur',
                        'Puchong, Selangor',
                        'Bangi, Selangor',
                        'Rawang, Selangor',
                        'Kepong, Kuala Lumpur',
                        'Wangsa Maju, Kuala Lumpur',
                        'Batu Caves, Selangor',
                        'Mont Kiara, Kuala Lumpur',
                      ],
                      searchTerm,
                      setSheetState,
                    ),
                    
                    _buildFilteredLocationSection(
                      'Northern Region', 
                      [
                        'Georgetown, Penang',
                        'Ipoh, Perak',
                        'Alor Setar, Kedah',
                        'Kangar, Perlis',
                        'Sungai Petani, Kedah',
                        'Taiping, Perak',
                        'Butterworth, Penang',
                        'Batu Ferringhi, Penang',
                        'Langkawi, Kedah',
                        'Kulim, Kedah',
                        'Teluk Intan, Perak',
                      ],
                      searchTerm,
                      setSheetState,
                    ),
                    
                    _buildFilteredLocationSection(
                      'Southern Region', 
                      [
                        'Johor Bahru, Johor',
                        'Malacca City, Malacca',
                        'Seremban, Negeri Sembilan',
                        'Batu Pahat, Johor',
                        'Muar, Johor',
                        'Pontian, Johor',
                        'Kluang, Johor',
                        'Segamat, Johor',
                        'Ayer Keroh, Malacca',
                        'Port Dickson, Negeri Sembilan',
                        'Iskandar Puteri, Johor',
                      ],
                      searchTerm,
                      setSheetState,
                    ),
                    
                    _buildFilteredLocationSection(
                      'East Coast', 
                      [
                        'Kuantan, Pahang',
                        'Kota Bharu, Kelantan',
                        'Kuala Terengganu, Terengganu',
                        'Kemaman, Terengganu',
                        'Dungun, Terengganu',
                        'Temerloh, Pahang',
                        'Bentong, Pahang',
                        'Tumpat, Kelantan',
                        'Genting Highlands, Pahang',
                        'Cameron Highlands, Pahang',
                        'Pasir Mas, Kelantan',
                      ],
                      searchTerm,
                      setSheetState,
                    ),
                    
                    _buildFilteredLocationSection(
                      'East Malaysia', 
                      [
                        'Kota Kinabalu, Sabah',
                        'Kuching, Sarawak',
                        'Miri, Sarawak',
                        'Sandakan, Sabah',
                        'Sibu, Sarawak',
                        'Tawau, Sabah',
                        'Bintulu, Sarawak',
                        'Lahad Datu, Sabah',
                        'Labuan',
                        'Limbang, Sarawak',
                        'Semporna, Sabah',
                      ],
                      searchTerm,
                      setSheetState,
                    ),
                    
                    // Add padding at the bottom for better scrolling
                    SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  // Helper method to build a location section with filtered options
  Widget _buildFilteredLocationSection(String title, List<String> locations, String searchTerm, StateSetter setSheetState) {
    // Filter locations based on search term
    final filteredLocations = _filterLocations(locations, searchTerm);
    
    // Don't show the section if no locations match the filter
    if (filteredLocations.isEmpty) {
      return SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: Color(0xFF130160),
                width: 4,
              ),
            ),
            color: Color(0xFFE8E1FF).withOpacity(0.3),
          ),
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF130160),
                ),
              ),
              SizedBox(width: 6),
              Icon(
                getRegionIcon(title),
                size: 18,
                color: Color(0xFF130160),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 4,
          runSpacing: 8,
          children: filteredLocations.map((location) => _buildLocationChip(location)).toList(),
        ),
        SizedBox(height: 24),
      ],
    );
  }
  
  // Helper method to get all locations for searching
  List<String> _getAllLocations() {
    return [
      // KL & Selangor
      'Kuala Lumpur',
      'Petaling Jaya, Selangor',
      'Shah Alam, Selangor',
      'Subang Jaya, Selangor',
      'Klang, Selangor',
      'Ampang, Selangor',
      'Setapak, Kuala Lumpur',
      'Cyberjaya, Selangor',
      'Putrajaya',
      'Kajang, Selangor',
      'Damansara, Selangor',
      'Cheras, Kuala Lumpur',
      'Puchong, Selangor',
      'Bangi, Selangor',
      'Rawang, Selangor',
      'Kepong, Kuala Lumpur',
      'Wangsa Maju, Kuala Lumpur',
      'Batu Caves, Selangor',
      'Mont Kiara, Kuala Lumpur',
      
      // Northern Region
      'Georgetown, Penang',
      'Ipoh, Perak',
      'Alor Setar, Kedah',
      'Kangar, Perlis',
      'Sungai Petani, Kedah',
      'Taiping, Perak',
      'Butterworth, Penang',
      'Batu Ferringhi, Penang',
      'Langkawi, Kedah',
      'Kulim, Kedah',
      'Teluk Intan, Perak',
      
      // Southern Region
      'Johor Bahru, Johor',
      'Malacca City, Malacca',
      'Seremban, Negeri Sembilan',
      'Batu Pahat, Johor',
      'Muar, Johor',
      'Pontian, Johor',
      'Kluang, Johor',
      'Segamat, Johor',
      'Ayer Keroh, Malacca',
      'Port Dickson, Negeri Sembilan',
      'Iskandar Puteri, Johor',
      
      // East Coast
      'Kuantan, Pahang',
      'Kota Bharu, Kelantan',
      'Kuala Terengganu, Terengganu',
      'Kemaman, Terengganu',
      'Dungun, Terengganu',
      'Temerloh, Pahang',
      'Bentong, Pahang',
      'Tumpat, Kelantan',
      'Genting Highlands, Pahang',
      'Cameron Highlands, Pahang',
      'Pasir Mas, Kelantan',
      
      // East Malaysia
      'Kota Kinabalu, Sabah',
      'Kuching, Sarawak',
      'Miri, Sarawak',
      'Sandakan, Sabah',
      'Sibu, Sarawak',
      'Tawau, Sabah',
      'Bintulu, Sarawak',
      'Lahad Datu, Sabah',
      'Labuan',
      'Limbang, Sarawak',
      'Semporna, Sabah',
    ];
  }
  
  // Helper method to get an appropriate icon for each region
  IconData getRegionIcon(String region) {
    if (region.contains('Kuala Lumpur') || region.contains('Selangor')) {
      return Icons.location_city;
    } else if (region.contains('Northern')) {
      return Icons.terrain;
    } else if (region.contains('Southern')) {
      return Icons.waves;
    } else if (region.contains('East Coast')) {
      return Icons.beach_access;
    } else if (region.contains('East Malaysia')) {
      return Icons.forest;
    }
    return Icons.place;
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Map view or fallback
          Expanded(
            child: Stack(
              children: [
                // Fallback when map has error
                if (_hasMapError)
                  Container(
                    color: Colors.grey[200],
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.map_outlined, size: 80, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            "Map could not be loaded",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Please check your internet connection",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                          SizedBox(height: 20),
                          ElevatedButton(
                            onPressed: _showLocationOptionsSheet,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF130160),
                              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              "Choose From List", 
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // OpenStreetMap if no error
                if (!_hasMapError) 
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _malaysiaCenter,
                      initialZoom: _defaultZoom,
                      onTap: (tapPosition, point) {
                        // Handle map tap
                        _updateMarker(point);
                        _getAddressFromLatLng(point);
                      },
                      // Enable interactive flags for panning, zooming, etc.
                      interactionOptions: InteractionOptions(
                        flags: InteractiveFlag.all,
                        enableMultiFingerGestureRace: true,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.hughub.mobile',
                        maxZoom: 19,
                      ),
                      MarkerLayer(markers: _markers),
                    ],
                  ),
                
                // Add an overlay with instructions when no location selected
                if (!_hasMapError && _currentLocation.isEmpty && !_isLoading)
                  Positioned(
                    top: MediaQuery.of(context).size.height * 0.35,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.touch_app, size: 40, color: Color(0xFF130160)),
                          SizedBox(height: 12),
                          Text(
                            "Tap on the map to select a location",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Or use the search bar below to find a specific location",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                
                // Back button at the top
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.black),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ),
                
                // Loading indicator
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
          
          // Location selection panel
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select Location',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF130160),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Search bar with improved UI
                Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search for location in Malaysia',
                            prefixIcon: const Icon(Icons.search, color: Colors.grey),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 15),
                          ),
                          onSubmitted: _searchLocation,
                        ),
                      ),
                      // Clear button
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: Icon(Icons.clear, color: Colors.grey),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                            });
                          },
                        ),
                      // Search button
                      IconButton(
                        icon: Icon(Icons.search, color: Color(0xFF130160)),
                        onPressed: () => _searchLocation(_searchController.text),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Current location with improved visualization
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _currentLocation.isEmpty 
                            ? Colors.grey.shade200 
                            : Color(0xFFE8E1FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        Icons.location_on,
                        color: _currentLocation.isEmpty 
                            ? Colors.grey 
                            : Color(0xFF130160),
                        size: 24,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Location',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            _currentLocation.isEmpty
                                ? 'No location selected yet'
                                : _currentLocation,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: _currentLocation.isEmpty ? Colors.grey : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                // Show button to open location list
                SizedBox(height: 16),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: _showLocationOptionsSheet,
                    icon: Icon(Icons.list, size: 18, color: Color(0xFF130160)),
                    label: Text(
                      "Choose from common locations",
                      style: TextStyle(color: Color(0xFF130160)),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Color(0xFF130160)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Save button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _currentLocation.isEmpty
                        ? null // Disable if no location selected
                        : () {
                            // Return the selected location to the previous screen
                            Navigator.of(context).pop(_currentLocation);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF130160),
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'SAVE ADDRESS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  // Helper method to build a location selection chip
  Widget _buildLocationChip(String location) {
    final bool isSelected = _currentLocation == location;
    return Material(
      child: InkWell(
        onTap: () => _selectLocationManually(location),
        child: Container(
          margin: EdgeInsets.only(right: 8, bottom: 8),
          decoration: BoxDecoration(
            color: isSelected ? Color(0xFF130160) : Colors.grey[200],
            borderRadius: BorderRadius.circular(50),
            boxShadow: isSelected ? [
              BoxShadow(
                color: Colors.black12,
                blurRadius: 4,
                offset: Offset(0, 2),
              )
            ] : null,
          ),
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.location_on,
                color: isSelected ? Colors.white : Color(0xFF130160),
                size: 16,
              ),
              SizedBox(width: 4),
              Text(
                location,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Method to filter locations based on search term
  List<String> _filterLocations(List<String> locations, String searchTerm) {
    if (searchTerm.isEmpty) {
      return locations;
    }
    return locations.where((location) => 
      location.toLowerCase().contains(searchTerm.toLowerCase())
    ).toList();
  }
} 