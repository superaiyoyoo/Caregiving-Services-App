import 'package:flutter/material.dart';
import '../services/job_data_service.dart';
import '../services/job_service.dart';
import '../functions/user_stats_calculator.dart';
import 'job_detail_screen.dart';
import 'post_job_screen.dart';
import 'deleted_jobs_screen.dart';
import '../components/job_card.dart';
import '../components/provider_bottom_nav_bar.dart';

class JobPostingDashboardScreen extends StatefulWidget {
  const JobPostingDashboardScreen({super.key});

  @override
  State<JobPostingDashboardScreen> createState() => _JobPostingDashboardScreenState();
}

class _JobPostingDashboardScreenState extends State<JobPostingDashboardScreen> {
  List<Map<String, dynamic>> _postedJobs = [];
  bool _isLoading = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = JobService.currentUserId;
    _loadPostedJobs();
  }

  // Load jobs posted by the current user
  Future<void> _loadPostedJobs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Make sure we have the latest currentUserId
      _currentUserId = JobService.currentUserId;

      if (_currentUserId == null) {
        setState(() {
          _postedJobs = [];
          _isLoading = false;
        });
        return;
      }

      // Refresh job data first to ensure we have the latest
      await JobDataService().refreshJobs();

      // Get only the current user's jobs directly from Firestore
      final userJobs = await JobService.getCurrentUserJobs();

      // Convert to Map format
      final userJobsAsMap = userJobs.map((job) {
        final Map<String, dynamic> jobMap = {
          'id': job.id,
          'title': job.title,
          'location': job.location,
          'jobType': job.timeType,
          'category': job.category,
          'salary': job.timeType == 'Full time' ? (job.monthlySalary ?? 0) : (job.hourlySalary ?? 0),
          'description': job.description ?? 'No description available',
          'children': job.children,
          'date': job.date,
          'userId': job.userId,
          'workingTime': job.workingTime,
        };

        // Add imagePaths if they exist
        if (job.imagePaths != null) {
          jobMap['imagePaths'] = job.imagePaths;
        }

        return jobMap;
      }).toList();

      print('Current user ID: $_currentUserId');
      print('Found ${userJobsAsMap.length} jobs for current user');

      setState(() {
        _postedJobs = userJobsAsMap;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading posted jobs: $e');
      setState(() {
        _postedJobs = [];
        _isLoading = false;
      });

      // Show error message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading posted jobs: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF130160),
        elevation: 0,
        title: const Text(
          'View My Posts',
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
          // User stats button
          IconButton(
            icon: const Icon(Icons.analytics_outlined, color: Colors.white),
            tooltip: 'View Statistics',
            onPressed: () {
              UserStatsCalculator.showUserStatsDialog(context);
            },
          ),
          // Deleted jobs history button
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'Deleted Jobs History',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const DeletedJobsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadPostedJobs,
        child: _postedJobs.isEmpty
            ? Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.work_off,
                size: 80,
                color: Colors.grey,
              ),
              const SizedBox(height: 20),
              const Text(
                'No jobs posted yet',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF130160),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Create a new job posting to get started',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  // Navigate to post job screen
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PostJobScreen(),
                    ),
                  ).then((_) {
                    // Reload jobs when returning
                    _loadPostedJobs();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF130160),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Create Job Posting'),
              ),
              const SizedBox(height: 15),
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DeletedJobsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.history, size: 20),
                label: const Text('View Deleted Jobs History'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        )
            : ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _postedJobs.length,
          itemBuilder: (context, index) {
            final job = _postedJobs[index];
            return Stack(
              children: [
                JobCard(
                  title: job['title'],
                  description: job['children'] ?? '',
                  location: job['location'] ?? '',
                  salary: job['salary'] ?? 0,
                  jobType: job['jobType'] ?? '',
                  category: job['category'] ?? '',
                  date: job['date'] ?? '',
                  workingTime: job['workingTime'],
                  isFavorite: false, // Always false since these are user's own jobs
                  onToggleFavorite: null, // No favorite functionality needed
                  onTap: () {
                    // Navigate to job detail screen
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => JobDetailScreen(
                          title: job['title'],
                          category: job['category'],
                          timeType: job['jobType'],
                          location: job['location'],
                          date: job['date'] ?? '',
                          children: job['children'] ?? '',
                          salary: job['salary'] is int ? job['salary'] : (job['salary'] as double).toInt(),
                          isHourlySalary: job['jobType'] == 'Part time' || job['jobType'] == 'One Time',
                          description: job['description'] ?? '',
                          imagePaths: job['imagePaths'] != null ? List<String>.from(job['imagePaths']) : null,
                          showApplyButton: false, // Hide Apply button when viewing from job posting dashboard
                          providerId: job['userId'],
                          jobId: job['id'],
                          workingTime: job['workingTime'],
                        ),
                      ),
                    );
                  },
                ),
                // Delete button positioned at the top right
                Positioned(
                  bottom: 30,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      // First check if job can be deleted (must be in PENDING status)
                      if (job['id'] != null) {
                        bool canDelete = await JobService.canDeleteJob(job['id']);
                        
                        if (!canDelete) {
                          // Show error message if the job cannot be deleted
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Job cannot be deleted. Only jobs with PENDING status can be deleted.'),
                              backgroundColor: Colors.red,
                              duration: Duration(seconds: 3),
                            ),
                          );
                          return;
                        }
                      }
                      
                      // If job can be deleted, show confirmation dialog
                      final shouldDelete = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          title: const Text(
                            'Delete Job',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF130160),
                            ),
                          ),
                          content: const Text(
                            'Are you sure you want to delete this job posting?',
                            style: TextStyle(fontSize: 16),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              style: TextButton.styleFrom(
                                foregroundColor: Color(0xFF130160),
                              ),
                              child: const Text('CANCEL'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Color(0xFF130160),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('DELETE'),
                            ),
                          ],
                        ),
                      );

                                  if (shouldDelete == true && job['id'] != null) {
                                    try {
                                      // Show loading indicator
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Deleting job...'),
                                          duration: Duration(seconds: 1),
                                        ),
                                      );

                                      // Delete job
                                      final success = await JobService.deleteJob(job['id']);

                                      if (success) {
                                        // Mark stats for refresh after successful deletion
                                        UserStatsCalculator.markStatsForRefresh();

                                        // Show success message
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Job deleted successfully'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );

                                        // Reload jobs first
                                        await _loadPostedJobs();

                            // Always show the updated stats dialog
                            await UserStatsCalculator.showUserStatsDialog(context);
                          } else {
                            // Check job status
                            String jobStatus = job['status'] ?? 'UNKNOWN';
                            
                            // Show specific error message if the job is not in PENDING status
                            if (jobStatus != 'PENDING') {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Job cannot be deleted. Only jobs with PENDING status can be deleted.'),
                                  backgroundColor: Colors.red,
                                  duration: Duration(seconds: 3),
                                ),
                              );
                            } else {
                              // Show generic error message
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to delete job'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          // Show error message
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error deleting job: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Navigate to post job screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PostJobScreen(),
            ),
          ).then((_) {
            // Reload jobs when returning
            _loadPostedJobs();
          });
        },
        backgroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
} 