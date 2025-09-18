import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mobile_assignmt/Screens/job_provider_filter_screen.dart';
import 'package:mobile_assignmt/Caregiver/findCaregiver_Profile.dart';
import '../services/job_data_service.dart';
import '../components/provider_bottom_nav_bar.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';
import '../functions/search_filter.dart';
import '../components/caregiver_card.dart';
import '../components/caregiverClass.dart';
import '../services/filteringService.dart';

class FindCaregiverScreen extends StatefulWidget {
  const FindCaregiverScreen({Key? key}) : super(key: key);

  @override
  State<FindCaregiverScreen> createState() => _FindCaregiverScreenState();
}

class _FindCaregiverScreenState extends State<FindCaregiverScreen> {
  final TextEditingController _searchController = TextEditingController(text: "");
  final TextEditingController _locationController = TextEditingController();

  // Active filters
  Map<String, dynamic>? _activeFilters;
  List<String> _activeFilterChips = [];
  List<Caregiver?> _caregivers = [];


  // Loading indicator
  bool _isLoading = true;

  // All jobs from Firestore
  List<Caregiver> _allCaregivers = [];

  // Filtered jobs
  List<Caregiver> _filteredCaregivers = [];

  @override
  void initState() {
    super.initState();
    // Load jobs from local storage
    _loadCaregivers();
    // Listen for changes to the job data
  }

  @override
  void dispose() {
    super.dispose();
    _searchController.dispose();
    _locationController.dispose();
  }

  // Load jobs from Firestore
  Future<void> _loadCaregivers() async {
    final FirebaseFirestore firestore = FirebaseFirestore.instance;

    try {
      QuerySnapshot caregiversSnapshot = await firestore
          .collection('users')
          .where('role', isEqualTo: 'seeker')// Fetch data from the 'caregivers' collection
          .get();

      final List<Caregiver?> loadedCaregivers = caregiversSnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        print("Fetched caregiver data: $data");

        // Check if jobType, monthlySalary, and hourlySalary exist, else set to null or default values
        List<String> jobTypes = List<String>.from(data['jobTypes'] ?? []);
        double? monthlySalary = data['monthlySalary']?.toDouble();
        double? hourlySalary = data['hourlySalary']?.toDouble();

        bool isValidCaregiver = false;

        print('Caregiver ${data['full_name']} - jobTypes: $jobTypes, hourly: $hourlySalary, monthly: $monthlySalary');
        if (jobTypes.contains('Full Time')) {
          isValidCaregiver = (monthlySalary ?? 0) > 0 && (hourlySalary ?? 0) == 0;
        } else if (jobTypes.contains('Part Time') || jobTypes.contains('One Time')) {
          isValidCaregiver = (hourlySalary ?? 0) > 0 && (monthlySalary ?? 0) == 0;
        }

        if (isValidCaregiver) {
          return Caregiver.fromJson(data);
        } else {
          print("Invalid data for caregiver: ${data['name']}");
          return null;
        }
      }).where((caregiver) => caregiver != null).toList();  // Remove any null entries from the list

      setState(() {
        _caregivers = loadedCaregivers;
        _allCaregivers = List.from(loadedCaregivers);
        _applyFilters();
        setState(() {
          _isLoading = false;
        });
      });
    } catch (e) {
      print("Error loading caregivers: $e");
      // Handle this with a UI error message if necessary
    }
  }

  // Apply filters to caregivers
  void _applyFilters() {
    if (_activeFilters == null || _activeFilters!.isEmpty) {
      // Default: show all caregivers
      _filteredCaregivers = List.from(_allCaregivers);
      return;
    }

    // Convert _allCaregivers to Map format for SearchFilterService
    List<Map<String, dynamic>> caregiversAsMap = _allCaregivers.map((caregiver) => _caregiverToMap(caregiver)).toList();

    // Use SearchFilterService to apply filters
    List<Map<String, dynamic>> filteredResults = SearchFilterService.applyFilterspro(caregiversAsMap, _activeFilters);

    // Convert results back to Job objects
    _filteredCaregivers = filteredResults.map((caregiverMap) {
      // Find the original job object to preserve all properties
      return _allCaregivers.firstWhere(
              (caregiver) => caregiver.email == caregiverMap['email'],
          orElse: () => Caregiver.fromJson(caregiverMap)
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    // Colors
    const Color bgColor = Color(0xFF130160); // Deep purple
    const Color searchHintColor = Color(0xFFB2B0C1); // Hint text color
    const Color orangeColor = Color(0xFFFFA726); // Orange for icons
    const Color chipColor = Color(0xFFF1E6FF); // Light orange background for chips

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: _isLoading
          ? const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF130160)),
            SizedBox(height: 16),
            Text(
              'Loading caregivers...',
              style: TextStyle(
                color: Color(0xFF130160),
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            // Header with search fields
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 0,
                  ),
                ],
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 0),
                      // Title
                      const Text(
                        'Find a caregiver',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Search field
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 5,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.search, color: searchHintColor),
                            hintText: 'Search a caregiver',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 15),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchCaregiverByKeyword(value);
                            });
                          },
                        ),
                      ),

                      const SizedBox(height: 15),

                      // Location field
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 5,
                              spreadRadius: 0,
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.location_on, color: orangeColor),
                            hintText: 'Filter by location',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 15),
                          ),
                          onChanged: (value) {
                            setState(() {
                              _filterCaregiverByLocation(value);
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Filter categories section
            Padding(
              padding: const EdgeInsets.only(top: 20, left: 20, right: 20),
              child: Row(
                children: [
                  // Filter button
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.tune,
                        color: Colors.white,
                        size: 24,
                      ),
                      onPressed: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => FilterScreen()),
                        );

                        if (result != null && result is Map<String, dynamic>) {
                          setState(() {
                            _activeFilters = result;

                            // Update location text field from filter
                            if (_activeFilters!.containsKey('location')) {
                              _locationController.text = _activeFilters!['location'];
                            } else {
                              // Clear location field if not in filters
                              _locationController.text = "";
                            }

                            _updateActiveFilterChips();

                            // Apply filters to job list
                            _applyFilters();
                          });

                          // Print the filter results for debugging
                          print('Filter Results: $_activeFilters');
                        }
                      },
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Filter chips
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _buildFilterChips(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Job listings
            if (_filteredCaregivers.isEmpty)
              const Padding(
                padding: EdgeInsets.all(20.0),
                child: Center(
                  child: Text(
                    'No caregiver found matching your filters',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ),
              )
            else
              ..._filteredCaregivers.map((caregiver) => Column(
                children: [
                  _buildCaregiverCard(
                      caregiver: caregiver
                  ),
                  const SizedBox(height: 15),
                ],
              )).toList(),

            const SizedBox(height: 20),

          ],
        ),
      ),

      bottomNavigationBar: ProviderBottomNavBar(index: 1),
    );
  }

  // Build filter chips based on active filters
  List<Widget> _buildFilterChips() {
    List<Widget> chips = [];

    for (int i = 0; i < _activeFilterChips.length; i++) {
      final chipText = _activeFilterChips[i];
      chips.add(
          _buildFilterChip(
              chipText,
              const Color(0xFFFFF1E6),
              true,
              onTap: () {
                setState(() {
                  // Use SearchFilterService to update filters after chip removal
                  _activeFilters = SearchFilterService.updateFilterAfterChipRemoval(_activeFilters, chipText);

                  // Update filter chips based on new filters
                  if (_activeFilters != null) {
                    _activeFilterChips = SearchFilterService.getFilterChipsFromFilter(_activeFilters!);

                    // Update location controller text if location was removed
                    if (chipText.startsWith('Location:') && !_activeFilters!.containsKey('location')) {
                      _locationController.text = "";
                    }
                  } else {
                    _activeFilterChips = [];
                    _locationController.text = "";
                  }

                  // Apply remaining filters or show all jobs
                  if (_activeFilters == null || _activeFilters!.isEmpty) {
                    _filteredCaregivers = List.from(_allCaregivers);
                  } else {
                    _applyFilters();
                  }
                });
              }
          )
      );

      if (i < _activeFilterChips.length - 1) {
        chips.add(const SizedBox(width: 10));
      }
    }

    return chips;
  }

  // Update filter chips based on active filters
  void _updateActiveFilterChips() {
    if (_activeFilters != null && _activeFilters!.isNotEmpty) {
      _activeFilterChips = SearchFilterService.getFilterChipsFromFilter(_activeFilters!);
    } else {
      _activeFilterChips = [];
    }
  }

  Widget _buildFilterChip(
      String text,
      Color bgColor,
      bool isSelected,
      {VoidCallback? onTap}
      ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? Border.all(color: const Color(0xFFFFA726), width: 1) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(
                color: isSelected ? const Color(0xFF130160) : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.close, size: 16, color: Color(0xFF130160)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _buildCaregiverCard({
    required Caregiver caregiver,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CaregiverProfilePage(
              caregiver: caregiver,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CaregiverCard(
                name: caregiver.name,
                location: caregiver.location,
                age: caregiver.age,
                salary: caregiver.getSalary(),
                jobType: caregiver.jobTypes ?? ['Unknown'],
                jobCategory: caregiver.jobCategory ?? ['Unknown'],
                about: caregiver.about,
                imageUrl: caregiver.profileImage, // pass the Uint8List image
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CaregiverProfilePage(
                        caregiver: caregiver,
                      )
                    )
                  );
                }
              ),
              Align(
                alignment: Alignment.centerRight,
              ),
            ],
          ),
        ),
    );
  }

  // Make the search method also use precise filtering
  void _searchCaregiverByKeyword(String value) {
    if (value.isEmpty) {
      // If search field is cleared, apply existing filters or show all
      if (_activeFilters == null || _activeFilters!.isEmpty) {
        setState(() {
          _filteredCaregivers = List.from(_allCaregivers);
        });
      } else {
        _applyFilters();
      }
      return;
    }

    // Convert _allCaregivers to Map format for SearchFilterService
    List<Map<String, dynamic>> caregiversAsMap =
    _allCaregivers.map((caregiver) => _caregiverToMap(caregiver)).toList();

    // Perform keyword search
    List<Map<String, dynamic>> searchResults =
    SearchFilterService.searchCaregivers(value, caregiversAsMap);

    // Apply filters on top of search results if present
    if (_activeFilters != null && _activeFilters!.isNotEmpty) {
      searchResults =
          SearchFilterService.applyFilters(searchResults, _activeFilters);
    }

    // Convert filtered results back to Caregiver objects
    List<Caregiver> filtered = searchResults.map((caregiverMap) {
      return _allCaregivers.firstWhere(
            (caregiver) => caregiver.email == caregiverMap['email'],
        orElse: () => Caregiver.fromJson(caregiverMap),
      );
    }).toList();

    setState(() {
      _filteredCaregivers = filtered;
    });
  }

  // Helper method to convert Job to Map for SearchFilterService
  Map<String, dynamic> _caregiverToMap(Caregiver caregiver) {
    final Map<String, dynamic> caregiverMap = {
      'name': caregiver.name,
      'location': caregiver.location,
      'dob': caregiver.dob,
      'age': caregiver.age,
      'jobTypes': caregiver.jobTypes,
      'jobCategory': caregiver.jobCategory,
      'monthlySalary': caregiver.monthlySalary,
      'hourlySalary': caregiver.hourlySalary,
      'about': caregiver.about,
      'email' : caregiver.email
    };

    // Add salary based on job type
    if (caregiver.jobTypes?.contains('Full time') == true && caregiver.monthlySalary != 0) {
      caregiverMap['salary'] = caregiver.monthlySalary;
      caregiverMap['monthlySalary'] = caregiver.monthlySalary;
    } else if ((caregiver.jobTypes?.contains('Part time') == true || caregiver.jobTypes?.contains('One Time') == true) && caregiver.hourlySalary != 0) {
      caregiverMap['salary'] = caregiver.hourlySalary;
      caregiverMap['hourlySalary'] = caregiver.hourlySalary;
    }

    // Add document ID if available
    if (caregiver.email != null) {
      caregiverMap['email'] = caregiver.email;
    }

    return caregiverMap;
  }

  void _filterCaregiverByLocation(String value) {
    if (value.isEmpty) {
      // If location field is cleared, remove location from active filters
      if (_activeFilters != null && _activeFilters!.containsKey('location')) {
        _activeFilters?.remove('location');

        // Remove location chip if present
        _activeFilterChips.removeWhere((chip) => chip.startsWith('Location:'));

        // If no filters left, set to null
        if (_activeFilters!.isEmpty) {
          _activeFilters = null;
        }
      }

      // Apply remaining filters or show all jobs
      if (_activeFilters == null || _activeFilters!.isEmpty) {
        _filteredCaregivers = List.from(_allCaregivers);
      } else {
        _applyFilters();
      }
      return;
    }

    // Update active filters with new location
    if (_activeFilters == null) {
      _activeFilters = {};
    }

    _activeFilters!['location'] = value;

    // Update filter chips
    _activeFilterChips.removeWhere((chip) => chip.startsWith('Location:'));
    _activeFilterChips.add('Location: $value');

    // Apply filters using SearchFilterService
    _applyFilters();
  }
}