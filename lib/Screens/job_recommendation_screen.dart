import 'package:flutter/material.dart';
import '../components/job_card.dart';
import 'job_detail_screen.dart';
import 'saved_job_screen.dart';
import '../services/saved_jobs_service.dart';
import '../services/job_data_service.dart';

class JobRecommendationScreen extends StatefulWidget {
  final List<Map<String, dynamic>> recommendedJobs;

  const JobRecommendationScreen({
    Key? key,
    required this.recommendedJobs,
  }) : super(key: key);

  @override
  State<JobRecommendationScreen> createState() => _JobRecommendationScreenState();
}

class _JobRecommendationScreenState extends State<JobRecommendationScreen> {
  List<Map<String, dynamic>> _currentJobs = [];

  @override
  void initState() {
    super.initState();
    
    // Initialize with the jobs passed from the previous screen
    _currentJobs = List.from(widget.recommendedJobs);
    
    // Add listeners for job and saved job changes
    SavedJobsService().addListener(_onSavedJobsChanged);
    JobDataService().addListener(_onJobsChanged);
    
    // Make sure we have the latest jobs from Firestore
    _refreshJobs();
  }

  void _onSavedJobsChanged() {
    if (mounted) setState(() {});
  }

  void _onJobsChanged() async {
    if (mounted) {
      try {
        // Refresh jobs from Firestore first
        await JobDataService().refreshJobs();

        setState(() {
          // Use getRecommendedJobs if the original list was unfiltered
          if (widget.recommendedJobs.length >= JobDataService().getJobsAsMap().length * 0.8) {
            _currentJobs = JobDataService().getRecommendedJobs();
            print('Using all recommended jobs: ${_currentJobs.length} jobs');
            return;
          }

          // Check if we can find any common filter criteria
          // First, try to find common category
          final categories = widget.recommendedJobs
              .map((job) => job['category'].toString())
              .toSet();

          if (categories.length == 1) {
            // Filter was likely by a single category
            final category = categories.first;
            _currentJobs = JobDataService().getJobsByCategory(category);
            print('Filtered jobs by category $category: ${_currentJobs.length} jobs');
            return;
          } 
          
          // Try to identify if there's a job type filter
          final jobTypes = widget.recommendedJobs
              .map((job) => job['jobType'].toString())
              .toSet();

          if (jobTypes.length == 1) {
            // Filter was likely by job type
            final jobType = jobTypes.first;
            _currentJobs = JobDataService().getJobsByType(jobType);
            print('Filtered jobs by job type $jobType: ${_currentJobs.length} jobs');
            return;
          }

          // If we can't determine the filter, use document IDs if available
          final jobIds = widget.recommendedJobs
              .where((job) => job.containsKey('id'))
              .map((job) => job['id'].toString())
              .toSet();

          if (jobIds.isNotEmpty) {
            final allJobs = JobDataService().getJobsAsMap();
            _currentJobs = allJobs
                .where((job) => job.containsKey('id') && jobIds.contains(job['id']))
                .toList();
            print('Filtered jobs by IDs: ${_currentJobs.length} jobs');
            return;
          }

          // If we still can't determine, fallback to all jobs
          _currentJobs = JobDataService().getRecommendedJobs();
          print('Fallback to all jobs: ${_currentJobs.length} jobs');
        });
      } catch (e) {
        print('Error refreshing job recommendation data: $e');
      }
    }
  }

  // Method to refresh jobs from Firestore
  Future<void> _refreshJobs() async {
    try {
      // Force a refresh from Firestore
      await JobDataService().refreshJobs();
      
      // Apply the same logic as in _onJobsChanged
      _onJobsChanged();
    } catch (e) {
      print('Error refreshing jobs in JobRecommendationScreen: $e');
    }
  }

  @override
  void dispose() {
    SavedJobsService().removeListener(_onSavedJobsChanged);
    JobDataService().removeListener(_onJobsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF130160),
        elevation: 0,
        title: const Text(
          'Job Recommendations',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.collections, color: Colors.white),
            tooltip: 'View Saved Job',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SavedJobScreen()),
              ).then((_) => setState(() {}));
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_currentJobs.length} Job Recommendations',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF130160),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _currentJobs.isEmpty
                  ? const Center(
                child: Text(
                  'No recommendations available',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
              )
                  : ListView.builder(
                itemCount: _currentJobs.length,
                itemBuilder: (context, index) {
                  final job = _currentJobs[index];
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
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
} 