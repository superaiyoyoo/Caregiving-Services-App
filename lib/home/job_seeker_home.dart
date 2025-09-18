import 'package:flutter/material.dart';
import 'package:mobile_assignmt/components/seeker_bottom_nav_bar.dart';
import '../components/job_card.dart';
import '../functions/search_filter.dart';
import '../Screens/find_job_screen.dart';
import '../Screens/job_recommendation_screen.dart';
import '../Screens/job_detail_screen.dart';
import '../Screens/category_jobs_screen.dart';
import '../services/job_data_service.dart';
import '../services/saved_jobs_service.dart';
import '../services/user_service.dart';

class JobSeekerHome extends StatefulWidget {
  const JobSeekerHome({super.key});

  @override
  State<JobSeekerHome> createState() => _JobSeekerHomeState();
}

class _JobSeekerHomeState extends State<JobSeekerHome> {
  final TextEditingController _searchController = TextEditingController();

  // User profile data
  bool _isProfileLoading = true;
  String? _userName;
  String? _profileImageBase64;

  // UserService instance
  final UserService _userService = UserService();

  // List to track active filter chips
  List<String> _activeFilterChips = [];

  // Store active filters
  Map<String, dynamic>? _activeFilters;

  // Filtered jobs 
  List<Map<String, dynamic>> _filteredJobs = [];

  // Loading state for jobs
  bool _isJobsLoading = true;

  // Category counts - dynamically calculated from jobs
  final Map<String, int> _categoryCounts = {
    'Child Care': 0,
    'Housekeeping': 0,
    'Pet Care': 0,
  };

  @override
  void initState() {
    super.initState();
    // Initialize services and load data
    _loadData();

    // Add listeners
    SavedJobsService().addListener(_onSavedJobsChanged);
    JobDataService().addListener(_onJobsChanged);
  }

  // Load all data needed for the screen
  Future<void> _loadData() async {
    try {
      setState(() {
        _isJobsLoading = true;
      });

      // First refresh jobs from Firestore
      await JobDataService().refreshJobs();

      // Then get jobs from the refreshed JobDataService
      final jobs = JobDataService().getJobsAsMap();
      print('Loaded ${jobs.length} jobs for JobSeekerHome');

      // Reset category counts
      _categoryCounts['Child Care'] = 0;
      _categoryCounts['Housekeeping'] = 0;
      _categoryCounts['Pet Care'] = 0;

      // Calculate category counts
      for (var job in jobs) {
        final category = job['category'] as String;
        if (_categoryCounts.containsKey(category)) {
          _categoryCounts[category] = (_categoryCounts[category] ?? 0) + 1;
        }
      }

      // Log category counts for debugging
      print('Category counts: $_categoryCounts');

      setState(() {
        _filteredJobs = jobs;
        _isJobsLoading = false;
      });

      // Load user profile data
      await _loadUserProfile();
    } catch (e) {
      print('Error loading data for JobSeekerHome: $e');
      setState(() {
        _filteredJobs = []; // Set to empty list on error
        _isJobsLoading = false;
      });
    }
  }

  void _onSavedJobsChanged() {
    if (mounted) setState(() {});
  }

  void _onJobsChanged() {
    if (mounted) {
      _loadData(); // Reload all data when jobs change to refresh category counts
    }
  }

  @override
  void dispose() {
    SavedJobsService().removeListener(_onSavedJobsChanged);
    JobDataService().removeListener(_onJobsChanged);
    super.dispose();
  }

  // This method will be used to search jobs using the SearchFilterService
  void _searchJobs(String value) {
    final allJobs = JobDataService().getJobsAsMap();

    setState(() {
      if (value.isEmpty) {
        // If search query is empty, just apply active filters
        if (_activeFilters != null && _activeFilters!.isNotEmpty) {
          _filteredJobs = SearchFilterService.applyFilters(allJobs, _activeFilters);
        } else {
          _filteredJobs = allJobs;
        }
        return;
      }

      // Use the SearchFilterService to search jobs
      _filteredJobs = SearchFilterService.searchJobs(value, allJobs);

      // Then apply any active filters
      if (_activeFilters != null && _activeFilters!.isNotEmpty) {
        _filteredJobs = SearchFilterService.applyFilters(_filteredJobs, _activeFilters);
      }
      
      // Debug search results
      print('Search query: "$value" returned ${_filteredJobs.length} matches');
    });
  }

  // Show filter dialog using the SearchFilterService
  void _showFilterDialog(BuildContext context) async {
    final result = await SearchFilterService.showJobSeekerFilterDialog(context);

    if (result != null) {
      setState(() {
        // Update active filters
        _activeFilters = result;

        // Generate filter chips
        _activeFilterChips = SearchFilterService.getFilterChipsFromFilter(result);

        // Apply all filters to get filtered results
        _filterJobs();
      });
    }
  }

  // Filter jobs based on all active filters using the SearchFilterService
  void _filterJobs() {
    if (_searchController.text.isNotEmpty) {
      // If there's a search query, run search first
      _searchJobs(_searchController.text);
    } else {
      setState(() {
        // Start with all jobs and apply filters
        _filteredJobs = SearchFilterService.applyFilters(JobDataService().getJobsAsMap(), _activeFilters);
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

      if (userData != null) {
        setState(() {
          if (userData['fullName'] != null && userData['fullName'].isNotEmpty) {
            _userName = userData['fullName'];
          }
          _profileImageBase64 = userData['profileImage'];
        });
      }
    } catch (e) {
      print('Error loading user profile: $e');
    } finally {
      setState(() {
        _isProfileLoading = false;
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
              // Gradient background with content
              Stack(
                children: [
                  // Gradient background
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
                                        ? 'Hi, $_userName'
                                        : 'Welcome!',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Find your perfect job here!',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CircleAvatar(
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
                                  onChanged: _searchJobs,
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

                        // Filter chips
                        if (_activeFilterChips.isNotEmpty) ...[
                          const SizedBox(height: 58),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10.0),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 10.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: _buildFilterChips(),
                                ),
                              ),
                            ),
                          ),
                        ] else
                          const SizedBox(height: 0),

                        // Specialization section
                        const SizedBox(height:15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Specialization',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF130160),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Specialization cards
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildSpecializationCard(
                                icon: Icons.pets,
                                title: 'Pet Care',
                                count: _categoryCounts['Pet Care']!,
                                color: const Color(0xFFE5F2FE),
                                iconColor: Colors.blue,
                              ),
                              _buildSpecializationCard(
                                icon: Icons.cleaning_services,
                                title: 'Housekeeping',
                                count: _categoryCounts['Housekeeping']!,
                                color: const Color(0xFFF1F8E9),
                                iconColor: Colors.green,
                              ),
                              _buildSpecializationCard(
                                icon: Icons.child_care,
                                title: 'Child Care',
                                count: _categoryCounts['Child Care']!,
                                color: const Color(0xFFFFF3E0),
                                iconColor: Colors.red,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 30),



                        // Job Recommendation section
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _isJobsLoading
                                    ? 'Job Recommendation (Loading...)'
                                    : 'Job Recommendation (${_filteredJobs.length})',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF130160),
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => JobRecommendationScreen(
                                      recommendedJobs: _filteredJobs,
                                    ),
                                  ),
                                );
                              },
                              child: const Text(
                                'See All',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),

                        // Show filtered jobs
                        if (_isJobsLoading)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20.0),
                              child: CircularProgressIndicator(
                                color: Color(0xFF130160),
                              ),
                            ),
                          )
                        else if (_filteredJobs.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 20.0),
                              child: Text(
                                'No jobs match your filters',
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          )
                        else
                          ..._filteredJobs.take(2).map((job) {
                            final isFavorite = SavedJobsService().isSaved(job);
                            return JobCard(
                              title: job['title'],
                              description: job.containsKey('children')
                                  ? job['children']
                                  : job['description'].toString().split('.').first,
                              location: job['location'],
                              salary: job['salary'],
                              jobType: job['jobType'],
                              category: job['category'],
                              date: job.containsKey('date') ? job['date'] : '',
                              workingTime: job.containsKey('workingTime') ? job['workingTime'] : null,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => JobDetailScreen(
                                      title: job['title'],
                                      category: job['category'],
                                      timeType: job['jobType'],
                                      location: job['location'],
                                      date: job.containsKey('date') ? job['date'] : '',
                                      children: job.containsKey('children') ? job['children'] : '',
                                      salary: job['salary'] is int ? job['salary'] : (job['salary'] as double).toInt(),
                                      isHourlySalary: job['jobType'] == 'Part time' || job['jobType'] == 'One time',
                                      description: job.containsKey('description') ? job['description'] : '',
                                      imagePaths: job.containsKey('imagePaths') ? List<String>.from(job['imagePaths']) : null,
                                      workingTime: job.containsKey('workingTime') ? job['workingTime'] : null,
                                      providerId: job['userId'],
                                      jobId: job['id'],
                                    ),
                                    fullscreenDialog: false,
                                    maintainState: true,
                                  ),
                                );
                              },
                              onToggleFavorite: () {
                                setState(() {
                                  if (isFavorite) {
                                    SavedJobsService().removeJob(job);
                                  } else {
                                    SavedJobsService().addJob(job);
                                  }
                                });
                              },
                              isFavorite: isFavorite,
                            );
                          }).toList(),

                        // Add bottom padding
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SeekerBottomNavBar(index: 0),
    );
  }


  // Build filter chips
  List<Widget> _buildFilterChips() {
    List<Widget> chips = [];

    for (int i = 0; i < _activeFilterChips.length; i++) {
      final chipText = _activeFilterChips[i];
      chips.add(
          FilterChipWidget(
              text: chipText,
              bgColor: const Color(0xFFFFF1E6),
              isSelected: true,
              onTap: () {
                setState(() {
                  // Use the SearchFilterService to update filters after chip removal
                  _activeFilters = SearchFilterService.updateFilterAfterChipRemoval(_activeFilters, chipText);

                  // Generate new filter chips based on updated filters
                  if (_activeFilters != null && _activeFilters!.isNotEmpty) {
                    _activeFilterChips = SearchFilterService.getFilterChipsFromFilter(_activeFilters!);
                  } else {
                    _activeFilterChips = [];
                  }

                  // Reapply filters
                  _filterJobs();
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
    required int count,
    required Color color,
    required Color iconColor,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Calculate width to fit 3 cards with padding
    final cardWidth = (screenWidth - 60) / 3; // 60 = padding on both sides and between cards

    return GestureDetector(
      onTap: () {
        // Navigate to category-specific jobs screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CategoryJobsScreen(
              category: title,
            ),
          ),
        );
      },
      child: Container(
        width: cardWidth,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 5),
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(icon, color: iconColor, size: 24),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF130160),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color bgColor) {
    // Define text color based on background
    Color textColor;
    if (bgColor == const Color(0xFFE1F5FE)) { // Blue background - Childcare
      textColor = Colors.blue.shade600;
    } else if (bgColor == const Color(0xFFFCE4EC)) { // Pink background - Full time
      textColor = Colors.pink.shade400;
    } else { // Grey background - Experienced
      textColor = Colors.grey.shade600;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
} 