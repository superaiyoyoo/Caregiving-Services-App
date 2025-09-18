import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:mobile_assignmt/components/provider_bottom_nav_bar.dart';
import 'package:mobile_assignmt/Caregiver/findCaregiver_Profile.dart';
import 'package:mobile_assignmt/services/filteringService.dart';
import 'package:mobile_assignmt/services/quickSearch.dart';
import '../Theme/app_theme.dart';
import '../components/caregiver_card.dart';
import '../functions/search_filter.dart';
import '../Screens/job_provider_profile_screen.dart';
import '../Caregiver/caregiverService.dart';
import '../services/user_service.dart';
import '../services/job_service.dart';
import '../components/caregiverClass.dart';


class JobProviderHome extends StatefulWidget {
  const JobProviderHome({Key? key}) : super(key: key);

  @override
  State<JobProviderHome> createState() => _JobProviderHomeState();
}

class _JobProviderHomeState extends State<JobProviderHome> {
  final TextEditingController _searchController = TextEditingController();

  // Change from List<String> to List<Map<String, dynamic>>
  List<Map<String, dynamic>> _activeFilterChips = [];

  // Store active filters
  Map<String, dynamic>? _activeFilters;

  // User profile data
  bool _isProfileLoading = true;
  String? _profileImageBase64;
  String? _userName;

  // Debug mode counter
  int _profileTapCount = 0;
  bool _showDebugOptions = false;
  bool _isFixingCollections = false;
  bool _isCleaningUp = false;

  // UserService instance
  final UserService _userService = UserService();

  // Caregiver service instance
  final CaregiverService _caregiverService = CaregiverService();

  // Caregiver data from Firestore
  List<Caregiver> _caregivers = [];
  List<Caregiver> _filteredCaregivers = []; // Now using Caregiver objects consistently
  bool _isLoadingCaregivers = true;

  @override
  void initState() {
    super.initState();

    // Load user profile data
    _loadUserProfile();

    // Load caregivers from Firestore
    _loadCaregivers();

    // Trigger job migration in background
    _migrateJobs();

    // Clean up any sample jobs that might have been created
    _cleanupSampleJobs();
  }

  // Helper function to convert a Caregiver to a Map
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
      'email': caregiver.email,
      'profileImage': caregiver.profileImage,
    };

    // Add salary based on job type
    if (caregiver.jobTypes?.contains('Full time') == true && caregiver.monthlySalary != 0) {
      caregiverMap['salary'] = caregiver.monthlySalary;
      caregiverMap['monthlySalary'] = caregiver.monthlySalary;
    } else if ((caregiver.jobTypes?.contains('Part time') == true || caregiver.jobTypes?.contains('One Time') == true) && caregiver.hourlySalary != 0) {
      caregiverMap['salary'] = caregiver.hourlySalary;
      caregiverMap['hourlySalary'] = caregiver.hourlySalary;
    }

    return caregiverMap;
  }

  // Load caregivers from Firestore
  Future<void> _loadCaregivers() async {
    setState(() {
      _isLoadingCaregivers = true;
    });

    try {
      // Fetch caregivers from Firestore
      final caregivers = await _caregiverService.getCaregivers();

      setState(() {
        _caregivers = caregivers;
        _filteredCaregivers = List.from(caregivers);
        _isLoadingCaregivers = false;
      });

      print('Loaded ${caregivers.length} caregivers from Firestore');
    } catch (e) {
      print('Error loading caregivers: $e');
      setState(() {
        _isLoadingCaregivers = false;
      });
    }
  }

  // Load user profile from Firestore
  Future<void> _loadUserProfile() async {
    setState(() {
      _isProfileLoading = true;
    });

    try {
      final userData = await _userService.getUserProfile();

      print('Job Provider Home - LoadUserProfile:');
      if (userData != null) {
        print('User data received with keys: ${userData.keys.join(", ")}');
        if (userData.containsKey('full_name')) {
          print('full_name exists: ${userData['full_name']}');
        } else {
          print('full_name key NOT found');
        }
        if (userData.containsKey('fullName')) {
          print('fullName exists (mapped for UI): ${userData['fullName']}');
        } else {
          print('fullName key NOT found');
        }

        setState(() {
          // Using the mapped fullName field for UI display
          _userName = userData['fullName'] ?? '';
          _profileImageBase64 = userData['profileImageBase64'];

          print('Set userName to: $_userName');
        });
      } else {
        print('userData is null');
      }
    } catch (e) {
      print('Error loading user profile: $e');
    } finally {
      setState(() {
        _isProfileLoading = false;
      });
    }
      }

  // Set up subcollection structure in background
  Future<void> _migrateJobs() async {
    try {
      final userService = UserService();
      // Run creation in background to avoid blocking the UI
      userService.migrateJobsToUserSubcollections().then((_) {
        print('Subcollection structure setup completed on home screen load');
      }).catchError((error) {
        print('Error during home screen subcollection setup: $error');
      });
    } catch (e) {
      print('Error setting up job subcollections: $e');
    }
  }

  // Clean up any sample jobs
  Future<void> _cleanupSampleJobs() async {
    try {
      // Run in background to avoid blocking UI
      JobService.cleanupSampleJobs().then((_) {
        print('Sample job cleanup completed');
      }).catchError((error) {
        print('Error during sample job cleanup: $error');
      });
    } catch (e) {
      print('Error setting up sample job cleanup: $e');
    }
  }

  // This method will be used to search caregivers using the SearchFilterService
  void _searchCaregivers(String value) {
    if (value.isEmpty) {
      setState(() {
        // If search text is empty, reset to original list with any active filters
        _filteredCaregivers = List.from(_caregivers);

        // Apply any active filters
        if (_activeFilters != null && _activeFilters!.isNotEmpty) {
          _filterCaregivers();
        }
      });
      return;
    }

    setState(() {
      // First convert caregivers to maps for searching
      List<Map<String, dynamic>> caregiversAsMap = _caregivers.map((c) => _caregiverToMap(c)).toList();

      // Use the SearchFilterService to search caregivers
      List<Map<String, dynamic>> searchResults = SearchFilterService.searchCaregivers(value, caregiversAsMap);

      // Convert search results back to Caregiver objects
      // This assumes you have a way to find a Caregiver by its email or other unique identifier
      _filteredCaregivers = searchResults.map((map) {
        // Find matching caregiver by email (assuming email is unique)
        return _caregivers.firstWhere(
                (c) => c.email == map['email'],
            orElse: () => _caregivers.first // Fallback, should not happen
        );
      }).toList();

      // Then apply any active filters
      if (_activeFilters != null && _activeFilters!.isNotEmpty) {
        _filterCaregivers();
      }
    });
  }

  // Show filter dialog using the SearchFilterService
  void _showFilterDialog(BuildContext context) async {
    final result = await SearchFilterService.showFilterDialog(context);

    if (result != null) {
      setState(() {
        // Update active filters
        _activeFilters = result;

        // Generate filter chips
        _activeFilterChips = CaregiverFilterService.getFilterChipsFromFilter(result);

        // Apply all filters to get filtered results
        _filterCaregivers();
      });
    }
  }

  // Filter caregivers based on all active filters
  void _filterCaregivers() {
    if (_activeFilters == null || _activeFilters!.isEmpty) {
      setState(() {
        // If no filters, restore original list (possibly filtered by search)
        if (_searchController.text.isEmpty) {
          _filteredCaregivers = List.from(_caregivers);
        } else {
          _searchCaregivers(_searchController.text);
        }
      });
      return;
    }

    setState(() {
      // Convert caregivers to maps for filtering
      List<Map<String, dynamic>> caregiversAsMap =
      (_searchController.text.isEmpty ? _caregivers : _filteredCaregivers)
          .map((c) => _caregiverToMap(c)).toList();

      // Apply filters
      List<Map<String, dynamic>> filteredResults =
      SearchFilterService.applyFilterspro(caregiversAsMap, _activeFilters);

      // Convert filtered results back to Caregiver objects
      _filteredCaregivers = filteredResults.map((map) {
        // Find matching caregiver by email
        return _caregivers.firstWhere(
                (c) => c.email == map['email'],
            orElse: () => _caregivers.first // Fallback
        );
      }).toList();
    });
  }

  // Manually fix collection structure issues
  Future<void> _fixCollectionStructure() async {
    try {
      if (_isFixingCollections) return; // Prevent multiple calls

      setState(() {
        _isFixingCollections = true;
      });

      // Show feedback to user
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Creating job collection structure...'),
          duration: Duration(seconds: 5),
        ),
      );

      // Step 1: Ensure user document and subcollection structure exists in both locations
      await JobService.ensureUserStructureExists();

      // Step 2: Force creation of subcollection with a temporary placeholder
      final result = await _userService.forceCreateSubcollection();

      // Step 3: Create a visible subcollection with a temporary placeholder
      final visibleResult = await JobService.createVisibleSubcollection();
      print('Created visible subcollection: $visibleResult');

      // Step 4: Clean up any lingering placeholders
      await JobService.cleanupSampleJobs();

      // Provide feedback based on result
      if (result && visibleResult) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Collection structure created successfully! Subcollections are now visible in Firebase console.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        // Show error message if it didn't work
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('There was an issue creating the collection structure. Please try again or contact support.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      print('Error creating collection structure: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() {
        _isFixingCollections = false;
      });
    }
  }

  // Show debug menu
  void _showDebugMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Debug Options',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: const Icon(Icons.construction),
                title: const Text('Create Collection Structure'),
                subtitle: const Text('Ensures job subcollections are properly created'),
                trailing: _isFixingCollections
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.arrow_forward_ios),
                enabled: !_isFixingCollections,
                onTap: () {
                  Navigator.pop(context);
                  _fixCollectionStructure();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.cleaning_services),
                title: const Text('Clean Up Temporary Documents'),
                subtitle: const Text('Removes temporary placeholders from Firestore'),
                trailing: _isCleaningUp
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.arrow_forward_ios),
                enabled: !_isCleaningUp,
                onTap: () {
                  Navigator.pop(context);
                  _manualCleanupSampleJobs();
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Reload Caregivers'),
                subtitle: const Text('Refreshes caregiver data from Firestore'),
                onTap: () {
                  Navigator.pop(context);
                  _loadCaregivers();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Reloading caregivers...'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const Divider(),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF130160),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Manually trigger cleanup of temporary placeholder documents with UI feedback
  Future<void> _manualCleanupSampleJobs() async {
    if (_isCleaningUp) return; // Prevent multiple calls

    setState(() {
      _isCleaningUp = true;
    });

    // Show feedback to user
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cleaning up temporary documents and placeholders...'),
        duration: Duration(seconds: 5),
      ),
    );

    try {
      // Run the cleanup
      await JobService.cleanupSampleJobs();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cleanup of temporary documents completed successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      print('Error cleaning up temporary documents: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() {
        _isCleaningUp = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              Stack(
                children: [
                  Container(
                    height: 200,
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: Color(0xFF130160),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(40),
                        bottomRight: Radius.circular(40),
                      ),
                    ),
                  ),

                  // Content
                  Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header with profile
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _userName != null && _userName!.isNotEmpty
                                        ? 'Hi, $_userName!'
                                        : 'Welcome!',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Find your perfect care here!',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                // Increment tap counter
                                _profileTapCount++;

                                // Check if we should enter debug mode (5 taps)
                                if (_profileTapCount >= 5 && !_showDebugOptions) {
                                  setState(() {
                                    _showDebugOptions = true;
                                  });

                                  // Show feedback
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Debug mode activated'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );

                                  // Show debug menu
                                  _showDebugMenu();
                                } else {
                                  // Regular profile navigation
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => const JobProviderProfileScreen()),
                                  ).then((_) {
                                    // Reload profile data when returning from profile screen
                                    _loadUserProfile();
                                  });
                                }
                              },
                              onLongPress: () {
                                // Alternative way to activate debug mode
                                if (!_showDebugOptions) {
                                  setState(() {
                                    _showDebugOptions = true;
                                  });
                                  _showDebugMenu();
                                }
                              },
                              child: CircleAvatar(
                                radius: 25,
                                backgroundColor: Colors.white,
                                child: _isProfileLoading
                                    ? const CircularProgressIndicator(
                                  color: Color(0xFF130160),
                                  strokeWidth: 2.0,
                                )
                                    : (_profileImageBase64 != null
                                    ? ClipOval(
                                  child: SizedBox(
                                    width: 50, // Matches 2x radius
                                    height: 50, // Matches 2x radius
                                    child: UserService.base64ToImage(_profileImageBase64),
                                  ),
                                )
                                    : const Icon(
                                  Icons.person,
                                  size: 50,
                                  color: Color(0xFF130160),
                                )),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Search bar
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 1,
                                blurRadius: 5,
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _searchController,
                                  decoration: const InputDecoration(
                                    hintText: 'Search',
                                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.symmetric(vertical: 15, horizontal: 20),
                                  ),
                                  onChanged: _searchCaregivers,
                                ),
                              ),

                              GestureDetector(
                                onTap: () => _showFilterDialog(context),
                                child: Container(
                                  margin: const EdgeInsets.all(8),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.orange,
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Icon(Icons.tune, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),
                      ],
                    ),
                  ),
                ],
              ),

              // Filter chips moved outside of the background stack
              if (_activeFilterChips.isNotEmpty) ...[
                const SizedBox(height: 15),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: _buildFilterChips(),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 0),
              ],

              // Specialization section
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Specialization',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF130160),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Specialization cards
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Expanded(
                            child: GestureDetector(
                              child: _buildSpecializationCard(
                                icon: Icons.child_care,
                                title: 'Child Care',
                                color: Colors.red[100]!,
                                iconColor: Colors.red,

                              ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => CaregiversListPage(caregiver: _caregivers,jobCategory: 'Child Care',)),
                                  );
                                }
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                              child: _buildSpecializationCard(
                                icon: Icons.home,
                                title: 'Housekeeping',
                                color: Colors.red[100]!,
                                iconColor: Colors.red,
                              ),
                                onTap: (){
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => CaregiversListPage(caregiver: _caregivers,jobCategory: 'Housekeeping',)),
                                  );
                                }
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GestureDetector(
                                child: _buildSpecializationCard(
                                  icon: Icons.pets,
                                  title: 'Pet Care',
                                  color: Colors.red[100]!,
                                  iconColor: Colors.red,

                                ),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (context) => CaregiversListPage(caregiver: _caregivers,jobCategory: 'Pet Care',)),
                                  );
                                }
                            ),
                          )

                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Recommendation section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Recommendation (${_filteredCaregivers.length})',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF130160),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // Loading indicator for caregivers
                    if (_isLoadingCaregivers)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20.0),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    // Show filtered caregivers
                    else if (_filteredCaregivers.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 20.0),
                          child: Text(
                            'No caregivers match your filters',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      )
                    else
                    // FIXED CAREGIVER CARD MAPPING
                      ..._filteredCaregivers.take(2).map((caregiver) => Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: CaregiverCard(
                          name: caregiver.name ?? 'No Name',
                          location: caregiver.location ?? 'Location not specified',
                          age: caregiver.age ?? 0,
                          jobCategory: caregiver.jobCategory ?? ['Not specified'],
                          jobType: caregiver.jobTypes ?? ['Not specified'],
                          salary: caregiver.getSalary(),
                          about: caregiver.about ?? 'No description',
                          imageUrl: caregiver.profileImage,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CaregiverProfilePage(caregiver: caregiver),
                              )
                            );
                          },
                        ),
                      )).toList(),

                    // Add bottom padding
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const ProviderBottomNavBar(index: 0),
    );
  }

  // Build filter chips - Modified to work with List<Map<String, dynamic>>
  List<Widget> _buildFilterChips() {
    List<Widget> chips = [];

    for (int i = 0; i < _activeFilterChips.length; i++) {
      final chipData = _activeFilterChips[i];
      final chipText = chipData['label'] as String; // Assuming 'label' is the key for display text
      final chipId = chipData['id'] as String; // Assuming 'id' is the key for identifying the filter

      chips.add(
          FilterChipWidget(
              text: chipText,
              bgColor: const Color(0xFFFFF1E6),
              isSelected: true,
              onTap: () {
                setState(() {
                  // Use the SearchFilterService to update filters after chip removal
                  _activeFilters = SearchFilterService.updateFilterAfterChipRemoval(_activeFilters, chipId);

                  // Remove chip from active filters - find and remove the correct map
                  _activeFilterChips.removeWhere((chip) => chip['id'] == chipId);

                  // Reapply filters
                  _filterCaregivers();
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

  Widget _buildSpecializationCard({
    required IconData icon,
    required String title,
    required Color color,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Color(0xFF130160),
            ),
          ),
        ],
      ),
    );
  }
}