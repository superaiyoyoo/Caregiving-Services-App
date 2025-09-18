import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../components/seeker_bottom_nav_bar.dart';
import 'job_seeker_filter_screen.dart';
import 'job_detail_screen.dart';
import 'category_jobs_screen.dart';
import '../services/job_service.dart';
import '../home/job_seeker_home.dart';
import '../services/job_data_service.dart';
import '../services/saved_jobs_service.dart';
import '../components/provider_bottom_nav_bar.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';
import '../functions/search_filter.dart';

// Job data model
class Job {
  final String title;
  final String date;
  final String timeType;
  final String children;
  final String location;
  final String category;
  final String status;
  final int? monthlySalary;
  final int? hourlySalary;
  final String? description;
  final List<String>? imagePaths; // Added for storing job images
  final String? workingTime; // Added for storing working time

  // Firebase-specific fields
  final String id; // Firestore document ID
  final String userId; // ID of user who posted the job
  final bool isPreset; // Whether this is a preset job
  final DateTime? createdAt; // When the job was created
  final DateTime? updatedAt; // When the job was last updated

  Job({
    required this.title,
    required this.date,
    required this.timeType,
    required this.children,
    required this.location,
    required this.category,
    this.status = 'PENDING',
    this.monthlySalary,
    this.hourlySalary,
    this.description,
    this.imagePaths,
    this.workingTime, // Initialize working time field
    required this.id,
    required this.userId,
    this.isPreset = false,
    this.createdAt,
    this.updatedAt,
  }) : assert(
  (timeType == 'Full time' && monthlySalary != null && hourlySalary == null) ||
      ((timeType == 'Part time' || timeType == 'One Time') && hourlySalary != null && monthlySalary == null),
  'Full time jobs should only have monthlySalary, Part time/One Time jobs should only have hourlySalary'
  );

  // Get the appropriate salary based on job type
  int getSalary() {
    return timeType == 'Full time' ? (monthlySalary ?? 0) : (hourlySalary ?? 0);
  }

  // Convert job to JSON
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'title': title,
      'date': date,
      'timeType': timeType,
      'children': children,
      'location': location,
      'category': category,
      'monthlySalary': monthlySalary,
      'hourlySalary': hourlySalary,
      'description': description,
      'imagePaths': imagePaths,
      'workingTime': workingTime, // Include working time in JSON
      'isPreset': isPreset,
      'status': status,
    };

    // Add optional fields if they exist
    data['id'] = id;
    data['userId'] = userId;

    return data;
  }

  // Create job from JSON
  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      title: json['title'] ?? 'Untitled Job',
      date: json['date'] ?? 'No date specified',
      timeType: json['timeType'] ?? 'Part time',
      children: json['children'] ?? 'Not specified',
      location: json['location'] ?? 'No location specified',
      category: json['category'] ?? 'Child Care',
      monthlySalary: json['timeType'] == 'Full time' ? json['monthlySalary'] : null,
      hourlySalary: json['timeType'] != 'Full time' ? json['hourlySalary'] : null,
      description: json['description'],
      imagePaths: json['imagePaths'] != null
          ? List<String>.from(json['imagePaths'])
          : null,
      workingTime: json['workingTime'], // Extract working time from JSON
      id: json['id'],
      userId: json['userId'],
      isPreset: json['isPreset'] ?? false,
      createdAt: json['createdAt'] != null
          ? (json['createdAt'] is DateTime
          ? json['createdAt']
          : (json['createdAt'] as Timestamp).toDate())
          : null,
      updatedAt: json['updatedAt'] != null
          ? (json['updatedAt'] is DateTime
          ? json['updatedAt']
          : (json['updatedAt'] as Timestamp).toDate())
          : null,
      status: json['status'] ?? 'PENDING',
    );
  }
}

class FindJobScreen extends StatefulWidget {
  const FindJobScreen({Key? key}) : super(key: key);

  @override
  State<FindJobScreen> createState() => _FindJobScreenState();
}

class _FindJobScreenState extends State<FindJobScreen> {
  final TextEditingController _searchController = TextEditingController(text: "");
  final TextEditingController _locationController = TextEditingController();

  // Active filters
  Map<String, dynamic>? _activeFilters;
  List<String> _activeFilterChips = [];

  // All jobs from Firestore
  List<Job> _allJobs = [];

  // Filtered jobs
  List<Job> _filteredJobs = [];

  @override
  void initState() {
    super.initState();
    // Load jobs immediately from cache
    _loadJobsImmediately();
    // Listen for changes to saved jobs
    SavedJobsService().addListener(_onSavedJobsChanged);
    // Listen for changes to the job data
    JobDataService().addListener(_onJobDataChanged);
  }

  void _onSavedJobsChanged() {
    if (mounted) setState(() {});
  }

  void _onJobDataChanged() {
    // Reload jobs when JobDataService changes
    _loadJobsImmediately();
  }

  @override
  void dispose() {
    SavedJobsService().removeListener(_onSavedJobsChanged);
    JobDataService().removeListener(_onJobDataChanged);
    super.dispose();
  }

  // Load jobs immediately from cache
  void _loadJobsImmediately() {
    // Get jobs from JobDataService's cache
    _allJobs = JobDataService().allJobs;
    print('Retrieved ${_allJobs.length} jobs from JobDataService cache');

    // Update filtered jobs (apply any active filters)
    if (_activeFilters != null && _activeFilters!.isNotEmpty) {
      _applyFilters();
    } else {
      _filteredJobs = List.from(_allJobs);
    }

    if (mounted) setState(() {});
    
    // Refresh data in the background
    JobDataService().refreshJobs().then((_) {
      // After refresh, update the jobs list
      _allJobs = JobDataService().allJobs;
      print('Updated with ${_allJobs.length} jobs after background refresh');
      
      // Apply filters to the refreshed data
      if (_activeFilters != null && _activeFilters!.isNotEmpty) {
        _applyFilters();
      } else {
        _filteredJobs = List.from(_allJobs);
      }
      
      if (mounted) setState(() {});
    }).catchError((e) {
      print('Error refreshing jobs in background: $e');
    });
  }

  // Load jobs from Firestore (used for pull-to-refresh)
  Future<void> _loadJobs() async {
    try {
      print('Refreshing jobs for FindJobScreen...');

      // Request job data service to refresh its data from Firestore
      await JobDataService().refreshJobs();
      print('Jobs refreshed from Firestore');

      // Get jobs from JobDataService
      _allJobs = JobDataService().allJobs;
      print('Retrieved ${_allJobs.length} jobs from JobDataService');

      // Update filtered jobs (apply any active filters)
      if (_activeFilters != null && _activeFilters!.isNotEmpty) {
        _applyFilters();
      } else {
        _filteredJobs = List.from(_allJobs);
      }

      if (mounted) setState(() {});
      print('FindJobScreen jobs refreshed successfully');
    } catch (e) {
      print('Error refreshing jobs for FindJobScreen: $e');
      // Don't clear existing jobs on error
    }
  }

  // Apply filters to jobs
  void _applyFilters() {
    if (_activeFilters == null || _activeFilters!.isEmpty) {
      // Default: show all jobs
      _filteredJobs = List.from(_allJobs);
      return;
    }

    // Convert _allJobs to Map format for SearchFilterService
    List<Map<String, dynamic>> jobsAsMap = _allJobs.map((job) => _jobToMap(job)).toList();

    // Use SearchFilterService to apply filters
    List<Map<String, dynamic>> filteredResults = SearchFilterService.applyFilters(jobsAsMap, _activeFilters);

    // Convert results back to Job objects
    _filteredJobs = filteredResults.map((jobMap) {
      // Find the original job object to preserve all properties
      return _allJobs.firstWhere(
              (job) => job.id == jobMap['id'],
          orElse: () => Job.fromJson(jobMap)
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
      body: RefreshIndicator(
        onRefresh: _loadJobs,
        child: SingleChildScrollView(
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
                          'Find a Job',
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
                              hintText: 'Search a job',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(vertical: 15),
                            ),
                            onChanged: (value) {
                              setState(() {
                                _searchJobsByKeyword(value);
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
                                _filterJobsByLocation(value);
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
                            MaterialPageRoute(builder: (context) => const JobSeekerFilterScreen()),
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
              if (_filteredJobs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(
                    child: Text(
                      'No jobs found matching your filters',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                )
              else
                ..._filteredJobs.map((job) => Column(
                  children: [
                    _buildJobCard(
                      job: job,
                      title: job.title,
                      date: job.date,
                      timeType: job.timeType,
                      children: job.children,
                      location: job.location,
                    ),
                    const SizedBox(height: 15),
                  ],
                )).toList(),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),

      bottomNavigationBar: SeekerBottomNavBar(index: 1),
    );
  }

  // Build filter chips based on active filters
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
                    _filteredJobs = List.from(_allJobs);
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

  Widget _buildJobCard({
    required Job job,
    required String title,
    required String date,
    required String timeType,
    required String children,
    required String location,
  }) {
    // Select the appropriate icon based on job category
    IconData jobIcon;
    Color iconColor;
    Color iconBgColor;

    switch (job.category) {
      case 'Child Care':
        jobIcon = Icons.child_care;
        iconColor = Colors.red;
        iconBgColor = const Color(0xFFFFF3E0);
        break;
      case 'Pet Care':
        jobIcon = Icons.pets;
        iconColor = Colors.blue;
        iconBgColor = const Color(0xFFE5F2FE);
        break;
      case 'Housekeeping':
        jobIcon = Icons.cleaning_services;
        iconColor = Colors.green;
        iconBgColor = const Color(0xFFF1F8E9);
        break;
      default:
        jobIcon = Icons.work;
        iconColor = Colors.orange;
        iconBgColor = const Color(0xFFFFF1E6);
    }

    // Convert job to Map for SavedJobsService
    final jobMap = job.toJson();
    jobMap['salary'] = job.getSalary();
    jobMap['jobType'] = job.timeType;

    // Check if this job is saved
    final isFavorite = SavedJobsService().isSaved(jobMap);

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => JobDetailScreen(
              title: title,
              category: job.category,
              timeType: timeType,
              location: location,
              date: date,
              children: children,
              salary: job.getSalary(),
              isHourlySalary: job.timeType != 'Full time',
              description: job.description,
              imagePaths: job.imagePaths,
              workingTime: job.workingTime,
              providerId: job.userId,
              jobId: job.id,
            ),
            fullscreenDialog: false,
            maintainState: true,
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
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title row
              Row(
                children: [
                  // Icon
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      jobIcon,
                      color: iconColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 15),
                  // Title
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF130160),
                      ),
                    ),
                  ),
                  // Love icon
                  IconButton(
                    icon: Icon(
                      isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: isFavorite ? Colors.red : Colors.grey,
                    ),
                    onPressed: () {
                      setState(() {
                        if (isFavorite) {
                          SavedJobsService().removeJob(jobMap);
                        } else {
                          SavedJobsService().addJob(jobMap);
                        }
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // Job details
              Row(
                children: [
                  const Icon(Icons.calendar_today, size: 18, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text(
                    date,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  const Icon(Icons.access_time, size: 18, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text(
                    timeType,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  const Icon(Icons.face, size: 18, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text(
                    children,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Row(
                children: [
                  const Icon(Icons.location_on, size: 18, color: Colors.grey),
                  const SizedBox(width: 10),
                  Text(
                    location,
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              // Replace the "Read more" text with the original VIEW DETAIL button
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => JobDetailScreen(
                          title: title,
                          category: job.category,
                          timeType: timeType,
                          location: location,
                          date: date,
                          children: children,
                          salary: job.getSalary(),
                          isHourlySalary: job.timeType != 'Full time',
                          description: job.description,
                          imagePaths: job.imagePaths,
                          workingTime: job.workingTime,
                          providerId: job.userId,
                          jobId: job.id,
                        ),
                        fullscreenDialog: false,
                        maintainState: true,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF130160),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('VIEW DETAIL'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Make the search method also use precise filtering
  void _searchJobsByKeyword(String value) {
    if (value.isEmpty) {
      // If search field is cleared, apply existing filters
      if (_activeFilters == null || _activeFilters!.isEmpty) {
        // If no active filters, show all jobs
        _filteredJobs = List.from(_allJobs);
      } else {
        _applyFilters();
      }
      return;
    }

    // Convert _allJobs to Map format for SearchFilterService
    List<Map<String, dynamic>> jobsAsMap = _allJobs.map((job) => _jobToMap(job)).toList();

    // Use SearchFilterService to search jobs
    List<Map<String, dynamic>> searchResults = SearchFilterService.searchJobs(value, jobsAsMap);

    // Apply active filters to search results if needed
    if (_activeFilters != null && _activeFilters!.isNotEmpty) {
      searchResults = SearchFilterService.applyFilters(searchResults, _activeFilters);
    }

    // Convert results back to Job objects
    _filteredJobs = searchResults.map((jobMap) {
      // Find the original job object to preserve all properties
      return _allJobs.firstWhere(
          (job) => job.id == jobMap['id'],
          orElse: () => Job.fromJson(jobMap)
      );
    }).toList();
    
    // Debug information
    print('Search query: "$value" returned ${_filteredJobs.length} matches (with filters: ${_activeFilters != null})');
  }

  // Helper method to convert Job to Map for SearchFilterService
  Map<String, dynamic> _jobToMap(Job job) {
    final Map<String, dynamic> jobMap = {
      'title': job.title,
      'location': job.location,
      'jobType': job.timeType,
      'category': job.category,
      'description': job.description ?? 'No description available',
      'children': job.children,
      'date': job.date,
      'employer': 'Employer', // Default value
    };

    // Add salary based on job type
    if (job.timeType == 'Full time' && job.monthlySalary != null) {
      jobMap['salary'] = job.monthlySalary;
      jobMap['monthlySalary'] = job.monthlySalary;
    } else if ((job.timeType == 'Part time' || job.timeType == 'One Time') && job.hourlySalary != null) {
      jobMap['salary'] = job.hourlySalary;
      jobMap['hourlySalary'] = job.hourlySalary;
    }

    // Add document ID if available
    if (job.id != null) {
      jobMap['id'] = job.id;
    }

    // Add userId if available
    if (job.userId != null) {
      jobMap['userId'] = job.userId;
    }

    // Add working time if available
    if (job.workingTime != null) {
      jobMap['workingTime'] = job.workingTime;
    }

    return jobMap;
  }

  void _filterJobsByLocation(String value) {
    if (value.isEmpty) {
      // If location field is cleared, remove location from active filters
      if (_activeFilters != null && _activeFilters!.containsKey('location')) {
        _activeFilters!.remove('location');

        // Remove location chip if present
        _activeFilterChips.removeWhere((chip) => chip.startsWith('Location:'));

        // If no filters left, set to null
        if (_activeFilters!.isEmpty) {
          _activeFilters = null;
        }
      }

      // Apply remaining filters or show all jobs
      if (_activeFilters == null || _activeFilters!.isEmpty) {
        _filteredJobs = List.from(_allJobs);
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