import 'package:flutter/material.dart';
import '../components/job_card.dart';
import '../services/saved_jobs_service.dart';
import 'job_detail_screen.dart';

class SavedJobScreen extends StatefulWidget {
  const SavedJobScreen({Key? key}) : super(key: key);

  @override
  State<SavedJobScreen> createState() => _SavedJobScreenState();
}

class _SavedJobScreenState extends State<SavedJobScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Refresh saved jobs from Firestore
    _refreshSavedJobs();
    // Listen for changes
    SavedJobsService().addListener(_onSavedJobsChanged);
  }

  @override
  void dispose() {
    SavedJobsService().removeListener(_onSavedJobsChanged);
    super.dispose();
  }

  void _onSavedJobsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _refreshSavedJobs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await SavedJobsService().loadSavedJobs();
    } catch (e) {
      print('Error refreshing saved jobs: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedJobs = SavedJobsService().savedJobs;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF130160),
        elevation: 0,
        title: const Text(
          'Saved Jobs',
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
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refreshSavedJobs,
            tooltip: 'Refresh saved jobs',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
        padding: const EdgeInsets.all(16.0),
        child: savedJobs.isEmpty
            ? const Center(
          child: Text(
            'No saved jobs',
            style: TextStyle(color: Colors.grey, fontSize: 16),
          ),
        )
            : ListView.builder(
          itemCount: savedJobs.length,
          itemBuilder: (context, index) {
            final job = savedJobs[index];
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
                  SavedJobsService().removeJob(job);
                });
              },
              isFavorite: true,
            );
          },
        ),
      ),
    );
  }
} 