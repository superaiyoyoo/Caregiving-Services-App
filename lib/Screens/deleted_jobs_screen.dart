import 'package:flutter/material.dart';
import '../services/deleted_jobs_service.dart';
import 'dart:convert';

class DeletedJobsScreen extends StatefulWidget {
  const DeletedJobsScreen({Key? key}) : super(key: key);

  @override
  State<DeletedJobsScreen> createState() => _DeletedJobsScreenState();
}

class _DeletedJobsScreenState extends State<DeletedJobsScreen> {
  final DeletedJobsService _deletedJobsService = DeletedJobsService();
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadDeletedJobs();
    // Listen for changes
    _deletedJobsService.addListener(_onDeletedJobsChanged);
  }
  
  @override
  void dispose() {
    _deletedJobsService.removeListener(_onDeletedJobsChanged);
    super.dispose();
  }
  
  void _onDeletedJobsChanged() {
    if (mounted) setState(() {});
  }
  
  Future<void> _loadDeletedJobs() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      await _deletedJobsService.loadDeletedJobs();
    } catch (e) {
      print('Error loading deleted jobs: $e');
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
    final deletedJobs = _deletedJobsService.deletedJobs;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF130160),
        elevation: 0,
        title: const Text(
          'Deleted Jobs History',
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
            onPressed: _loadDeletedJobs,
            tooltip: 'Refresh deleted jobs',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: deletedJobs.isEmpty
                  ? const Center(
                      child: Text(
                        'No deleted jobs history',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    )
                  : ListView.builder(
                      itemCount: deletedJobs.length,
                      itemBuilder: (context, index) {
                        final job = deletedJobs[index];
                        return _buildDeletedJobCard(job);
                      },
                    ),
            ),
    );
  }
  
  Widget _buildDeletedJobCard(Map<String, dynamic> job) {
    // Debug print to see job structure
    print('Building job card with data: ${job.keys.toList()}');
    if (job.containsKey('jobData')) {
      print('jobData type: ${job['jobData'].runtimeType}');
      if (job['jobData'] is Map) {
        print('jobData keys: ${(job['jobData'] as Map).keys.toList()}');
      } else if (job['jobData'] is String) {
        print('jobData is String, attempting to parse...');
        try {
          final parsedData = json.decode(job['jobData'] as String);
          print('Parsed jobData keys: ${parsedData.keys.toList()}');
        } catch (e) {
          print('Failed to parse jobData string: $e');
        }
      }
    }
    
    if (job.containsKey('deletedAt')) {
      print('deletedAt exists with type: ${job['deletedAt'].runtimeType}');
      print('deletedAt value: ${job['deletedAt']}');
    } else {
      print('No deletedAt field found in job');
    }
    
    if (job.containsKey('deleted_at')) {
      print('deleted_at exists with type: ${job['deleted_at'].runtimeType}');
      print('deleted_at value: ${job['deleted_at']}');
    }
    
    final title = _deletedJobsService.getJobTitle(job);
    final deletedDate = _deletedJobsService.getFormattedDate(job);
    final jobType = _deletedJobsService.getJobType(job);
    final jobCategory = _deletedJobsService.getJobCategory(job);
    final jobLocation = _deletedJobsService.getJobLocation(job);
    final jobDescription = _deletedJobsService.getJobDescription(job);
    final jobSalary = _deletedJobsService.getJobSalary(job);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with title and deletion date
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF130160),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Deleted on: $deletedDate',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.red.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Job details
            Row(
              children: [
                Icon(Icons.work, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Text(
                  jobType,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 16),
                Icon(Icons.category, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Text(
                  jobCategory,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Location
            Row(
              children: [
                Icon(Icons.location_on, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    jobLocation,
                    style: TextStyle(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Salary
            Row(
              children: [
                Icon(Icons.monetization_on, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Text(
                  jobSalary,
                  style: TextStyle(
                    color: Colors.grey.shade700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Description
            Text(
              jobDescription,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            
            const SizedBox(height: 12),
            
            // Restoration info
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.orange.shade800),
                const SizedBox(width: 8),
                Text(
                  'Deleted jobs cannot be restored',
                  style: TextStyle(
                    color: Colors.orange.shade800,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
} 