import 'package:flutter/material.dart';
import 'job_detail_screen.dart';
import '../services/job_data_service.dart';
import '../services/saved_jobs_service.dart';

class CategoryJobsScreen extends StatefulWidget {
  final String category;

  const CategoryJobsScreen({
    super.key,
    required this.category,
  });

  @override
  State<CategoryJobsScreen> createState() => _CategoryJobsScreenState();
}

class _CategoryJobsScreenState extends State<CategoryJobsScreen> {
  List<Map<String, dynamic>> _allCategoryJobs = [];
  List<Map<String, dynamic>> _filteredJobs = [];
  String _selectedJobType = "All"; // Default to show all job types

  @override
  void initState() {
    super.initState();
    // Load jobs immediately without showing loading state
    _loadJobsImmediately();
    // Listen for changes to saved jobs and job data
    SavedJobsService().addListener(_onSavedJobsChanged);
    JobDataService().addListener(_onJobDataChanged);
  }

  void _onSavedJobsChanged() {
    if (mounted) setState(() {});
  }

  void _onJobDataChanged() {
    _loadJobsImmediately();
  }

  @override
  void dispose() {
    SavedJobsService().removeListener(_onSavedJobsChanged);
    JobDataService().removeListener(_onJobDataChanged);
    super.dispose();
  }

  // Load jobs immediately without showing loading state
  void _loadJobsImmediately() {
    // Get jobs directly from JobDataService's cache
    _allCategoryJobs = JobDataService().getJobsByCategory(widget.category);
    print('Loaded ${_allCategoryJobs.length} jobs for category: ${widget.category}');

    // Apply job type filter
    _applyJobTypeFilter();

    // Refresh UI if needed
    if (mounted) setState(() {});
    
    // Then refresh data in the background
    JobDataService().refreshJobs().then((_) {
      // After refresh, update the jobs list
      _allCategoryJobs = JobDataService().getJobsByCategory(widget.category);
      _applyJobTypeFilter();
      if (mounted) setState(() {});
    });
  }

  // Load jobs filtered by the selected category (used for pull-to-refresh)
  Future<void> _loadJobs() async {
    try {
      // Request JobDataService to refresh from Firestore
      await JobDataService().refreshJobs();

      // Use the dedicated method to get jobs by category
      _allCategoryJobs = JobDataService().getJobsByCategory(widget.category);
      print('Refreshed ${_allCategoryJobs.length} jobs for category: ${widget.category}');

      // Apply job type filter if needed
      _applyJobTypeFilter();

      if (mounted) setState(() {});
    } catch (e) {
      print('Error loading jobs from Firestore: $e');
      if (mounted) {
        setState(() {
          // Don't clear existing jobs on error, just keep current state
        });
      }
    }
  }

  // Apply job type filter
  void _applyJobTypeFilter() {
    if (_selectedJobType == "All") {
      // Show all jobs in this category
      _filteredJobs = List.from(_allCategoryJobs);
    } else {
      // Filter by job type
      _filteredJobs = _allCategoryJobs.where((job) =>
      job['jobType'] == _selectedJobType || job['timeType'] == _selectedJobType
      ).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get the appropriate icon and color based on category
    IconData categoryIcon;
    Color iconColor;
    Color iconBgColor;
    Color bgColor = const Color(0xFF130160); // Deep purple for header

    switch (widget.category) {
      case 'Child Care':
        categoryIcon = Icons.child_care;
        iconColor = Colors.red;
        iconBgColor = Color(0xFFFFF3E0);
        break;
      case 'Pet Care':
        categoryIcon = Icons.pets;
        iconColor = Colors.blue;
        iconBgColor = Color(0xFFE5F2FE);
        break;
      case 'Housekeeping':
        categoryIcon = Icons.cleaning_services;
        iconColor = Colors.green;
        iconBgColor = Color(0xFFF1F8E9);
        break;
      default:
        categoryIcon = Icons.work;
        iconColor = Colors.orange;
        iconBgColor = Color(0xFFFFF1E6);
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: RefreshIndicator(
        onRefresh: _loadJobs,
        child: Column(
          children: [
            // Header with category name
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
                  padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 20.0, bottom: 0.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back button
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Category title with icon
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: iconBgColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              categoryIcon,
                              color: iconColor,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 15),
                          Text(
                            '${widget.category} Jobs',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Job type filter chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildFilterChip("All"),
                            const SizedBox(width: 10),
                            _buildFilterChip("Full time"),
                            const SizedBox(width: 10),
                            _buildFilterChip("Part time"),
                            const SizedBox(width: 10),
                            _buildFilterChip("One Time"),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),
                    ],
                  ),
                ),
              ),
            ),

            // Job count and sorting options
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_filteredJobs.length} Jobs Found',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF130160),
                    ),
                  ),
                ],
              ),
            ),

            // Job listings
            Expanded(
              child: _filteredJobs.isEmpty
                  ? const Center(
                child: Text(
                  'No jobs found for this filter',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _filteredJobs.length,
                itemBuilder: (context, index) {
                  final job = _filteredJobs[index];
                  return Column(
                    children: [
                      _buildJobCard(job),
                      const SizedBox(height: 15),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build filter chip for job types
  Widget _buildFilterChip(String jobType) {
    final bool isSelected = _selectedJobType == jobType;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedJobType = jobType;
          _applyJobTypeFilter();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Color(0xFFFFF3E0) : Color(0xFF2C2C66),
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: const Color(0xFFFFA726), width: 1)
              : null,
        ),
        child: Text(
          jobType,
          style: TextStyle(
            fontSize: 13,
            color: isSelected ? const Color(0xFF130160) : Colors.white,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  // Build job card
  Widget _buildJobCard(Map<String, dynamic> job) {
    // Select the appropriate icon based on job category
    IconData jobIcon;
    Color iconColor;
    Color iconBgColor;

    switch (job['category']) {
      case 'Child Care':
        jobIcon = Icons.child_care;
        iconColor = Colors.red;
        iconBgColor = Color(0xFFFFF3E0);
        break;
      case 'Pet Care':
        jobIcon = Icons.pets;
        iconColor = Colors.blue;
        iconBgColor = Color(0xFFE5F2FE);
        break;
      case 'Housekeeping':
        jobIcon = Icons.cleaning_services;
        iconColor = Colors.green;
        iconBgColor = Color(0xFFF1F8E9);
        break;
      default:
        jobIcon = Icons.work;
        iconColor = Colors.orange;
        iconBgColor = Color(0xFFFFF1E6);
    }

    // Check if this job is saved
    final isFavorite = SavedJobsService().isSaved(job);

    return Container(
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
                    job['title'],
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
                        SavedJobsService().removeJob(job);
                      } else {
                        SavedJobsService().addJob(job);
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
                  job['date'] ?? '',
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
                  job['jobType'] ?? job['timeType'] ?? '',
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
                  job['children'] ?? '',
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
                  job['location'],
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // View detail button
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => JobDetailScreen(
                        title: job['title'],
                        category: job['category'],
                        timeType: job['jobType'] ?? job['timeType'],
                        location: job['location'],
                        date: job['date'] ?? '',
                        children: job['children'] ?? '',
                        salary: job['salary'] is int ? job['salary'] : (job['salary'] as double).toInt(),
                        isHourlySalary: job['jobType'] == 'Part time' || job['jobType'] == 'One Time',
                        description: job['description'] ?? '',
                        imagePaths: job['imagePaths'] != null ? List<String>.from(job['imagePaths']) : null,
                        jobId: job['id'],
                        providerId: job['userId'],
                        workingTime: job['workingTime'],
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
    );
  }
} 