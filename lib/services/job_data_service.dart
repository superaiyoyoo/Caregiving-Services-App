import '../Screens/find_job_screen.dart';
import 'package:flutter/foundation.dart';
import '../services/job_service.dart';
import 'saved_jobs_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

class JobDataService extends ChangeNotifier {
  // Singleton pattern
  static final JobDataService _instance = JobDataService._internal();
  factory JobDataService() => _instance;

  // The combined list of all jobs (from all users)
  List<Job> allJobs = [];
  bool _isLoading = false;
  
  // Set to keep track of deleted job IDs
  final Set<String> _deletedJobIds = {};
  
  // Firestore instance
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // List to keep track of Firestore subscription
  final List<StreamSubscription<QuerySnapshot>> _subscriptions = [];

  // No longer using preset jobs - all jobs are fetched from Firestore
  final List<Job> presetJobs = [];

  // Constructor that loads jobs from Firestore
  JobDataService._internal() {
    // Set up real-time listeners for job changes first
    _setupFirestoreListeners();
    
    // Then load initial jobs from Firestore
    refreshJobs();
  }
  
  // Dispose of subscriptions when the service is no longer needed
  void dispose() {
    for (var subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    super.dispose();
  }
  
  // Set up Firestore listeners for job changes
  void _setupFirestoreListeners() {
    print('Setting up Firestore listeners for job changes');
    
    try {
      // Listen to current user's jobs
      final currentUser = _auth.currentUser;
      if (currentUser != null) {
        // First, set up listener for user's own jobs
        final userJobsSubscription = _firestore
            .collection('users')
            .doc(currentUser.uid)
            .collection('postJobs')
            .snapshots()
            .listen((snapshot) {
              print('User jobs collection changed, refreshing jobs');
              _handleFirestoreChanges(snapshot);
            }, onError: (error) {
              print('Error listening to user jobs: $error');
            });
        
        _subscriptions.add(userJobsSubscription);
        
        // Also listen to jobs collection for this user
        final jobsSubscription = _firestore
            .collection('jobs')
            .doc(currentUser.uid)
            .collection('postJobs')
            .snapshots()
            .listen((snapshot) {
              print('Jobs collection changed, refreshing jobs');
              _handleFirestoreChanges(snapshot);
            }, onError: (error) {
              print('Error listening to jobs collection: $error');
            });
        
        _subscriptions.add(jobsSubscription);
      }
      
      // Listen to global jobs collection changes
      final globalJobsSubscription = _firestore
          .collectionGroup('postJobs')
          .snapshots()
          .listen((snapshot) {
            print('Global postJobs collection changed, refreshing jobs');
            refreshJobs();
          }, onError: (error) {
            print('Error listening to global postJobs: $error');
          });
      
      _subscriptions.add(globalJobsSubscription);
      
      print('Firestore listeners set up successfully');
    } catch (e) {
      print('Error setting up Firestore listeners: $e');
    }
  }
  
  // Handle Firestore changes
  void _handleFirestoreChanges(QuerySnapshot snapshot) {
    // Look for deleted documents
    if (snapshot.docChanges.any((change) => change.type == DocumentChangeType.removed)) {
      print('Detected job deletion in Firestore');
      
      // Get IDs of deleted jobs
      final deletedIds = snapshot.docChanges
          .where((change) => change.type == DocumentChangeType.removed)
          .map((change) => change.doc.id)
          .toList();
      
      print('Deleted job IDs: $deletedIds');
      
      // Check if we need to update the UI
      bool needUIUpdate = false;
      
      // Add to deleted jobs set
      for (final id in deletedIds) {
        if (!_deletedJobIds.contains(id)) {
          _deletedJobIds.add(id);
          needUIUpdate = true;
        }
      }
      
      // Immediately remove deleted jobs from local list for instant UI update
      if (needUIUpdate) {
        print('Immediately removing deleted jobs from local list');
        allJobs.removeWhere((job) => deletedIds.contains(job.id));
        
        // Remove from saved jobs as well
        for (final id in deletedIds) {
          _removeJobFromSavedJobs(id);
        }
        
        // Notify listeners to update UI immediately
        notifyListeners();
      }
      
      // Also schedule a full refresh to ensure consistency
      // Use a slight delay to allow the immediate UI update to process first
      Future.delayed(Duration(milliseconds: 100), () {
        refreshJobs(skipDeletedCheck: true);
      });
    } else if (snapshot.docChanges.any((change) => 
        change.type == DocumentChangeType.added || 
        change.type == DocumentChangeType.modified)) {
      // If jobs were added or modified, also refresh
      print('Detected job addition or modification in Firestore');
      refreshJobs();
    }
  }

  // Static saveJob method for direct posting to jobs collection
  static Future<bool> saveJob(Job job) async {
    try {
      // Use the JobService's method to save to the legacy collection
      final success = await JobService.saveJob(job);

      if (success) {
        // Also refresh the singleton instance to keep data in sync
        await _instance.refreshJobs();
      }

      return success;
    } catch (e) {
      print('JobDataService.saveJob error: $e');
      return false;
    }
  }

  // Refresh jobs from Firestore
  Future<void> refreshJobs({bool skipDeletedCheck = false}) async {
    if (_isLoading) {
      print('JobDataService: refreshJobs called while already loading, ignoring');
      return;
    }

    // Store original jobs to restore in case of error
    final originalJobs = List<Job>.from(allJobs);
    
    try {
      _isLoading = true;
      print('JobDataService: Refreshing jobs from Firestore...');

      // Get all jobs from all users' subcollections in Firestore
      print('JobDataService: Calling JobService.getAllJobs()...');
      final firestoreJobs = await JobService.getAllJobs();
      print('JobDataService: Retrieved ${firestoreJobs.length} jobs from Firestore');

      // Check for jobs that were previously in the list but are now deleted
      // Skip this if we're refreshing after real-time updates already handled deletions
      if (!skipDeletedCheck && allJobs.isNotEmpty) {
        final newJobIds = firestoreJobs.map((job) => job.id).toSet();
        final oldJobIds = allJobs.map((job) => job.id).toSet();
        
        // Find jobs that existed before but are not in the new list
        final deletedJobIds = oldJobIds.difference(newJobIds);
        
        if (deletedJobIds.isNotEmpty) {
          print('JobDataService: Detected ${deletedJobIds.length} deleted jobs');
          
          // Add these to the tracked deleted jobs
          _deletedJobIds.addAll(deletedJobIds);
          
          // For each deleted job, ensure it's removed from saved jobs
          for (final deletedJobId in deletedJobIds) {
            _removeJobFromSavedJobs(deletedJobId);
          }
        }
      }

      // Log some details about the retrieved jobs
      if (firestoreJobs.isNotEmpty) {
        print('JobDataService: First job title: "${firestoreJobs.first.title}"');

        // Count jobs by category
        final Map<String, int> categoryCounts = {};
        for (var job in firestoreJobs) {
          final category = job.category;
          categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
        }

        print('JobDataService: Jobs by category: $categoryCounts');
        
        // All jobs are now retrieved from Firestore
        allJobs = firestoreJobs;

        print('JobDataService: Updated allJobs list with ${allJobs.length} total jobs');

        // Notify listeners that jobs have changed
        print('JobDataService: Notifying listeners about job changes');
        notifyListeners();
      } else {
        print('JobDataService: No jobs found in Firestore');
        // Keep existing jobs if no new ones found (could be a connectivity issue)
        if (originalJobs.isNotEmpty) {
          print('JobDataService: Keeping ${originalJobs.length} existing jobs');
        } else {
          allJobs = [];
          print('JobDataService: Set jobs to empty list');
          notifyListeners();
        }
      }
    } catch (e) {
      print('JobDataService: Error refreshing jobs: $e');
      // Restore original jobs on error to maintain consistency
      allJobs = originalJobs;
      print('JobDataService: Restored ${originalJobs.length} original jobs after error');
      
      // Provide stack trace in debug mode
      assert(() {
        print('JobDataService: Stack trace:');
        print(StackTrace.current);
        return true;
      }());
      
      // Still notify listeners even on error
      notifyListeners();
    } finally {
      _isLoading = false;
      print('JobDataService: Refresh completed');
    }
  }

  // Helper method to remove a job from saved jobs when it's deleted from Firestore
  void _removeJobFromSavedJobs(String jobId) {
    print('JobDataService: Removing deleted job $jobId from saved jobs');
    try {
      // Get the SavedJobsService instance
      final savedJobsService = SavedJobsService();
      
      // Check if this job is in saved jobs and remove it
      savedJobsService.removeJobById(jobId);
    } catch (e) {
      print('JobDataService: Error removing job $jobId from saved jobs: $e');
    }
  }

  // Add a new job to Firestore
  Future<bool> addJobToFirebase(Job job) async {
    try {
      final success = await JobService.saveJob(job);

      if (success) {
        // Refresh jobs from Firestore to get the new job with its ID
        await refreshJobs();
        print('Job successfully added to Firestore and local cache refreshed');
      } else {
        print('Failed to save job to Firestore');
      }

      return success;
    } catch (e) {
      print('Error adding job to Firebase: $e');
      return false;
    }
  }

  // Add a new job to the list (immediately for UI)
  void addJob(Job job) {
    allJobs.add(job);
    notifyListeners(); // Notify all listeners that the job list has changed

    // Then save to Firestore in background
    addJobToFirebase(job).then((success) {
      if (!success) {
        print('Failed to save job to Firestore. Will retry on next app launch.');
      }
    });
  }

  // Delete a job
  Future<bool> deleteJob(String jobId) async {
    try {
      final success = await JobService.deleteJob(jobId);

      if (success) {
        // Add to the set of deleted job IDs
        _deletedJobIds.add(jobId);
        
        // Remove from local list
        allJobs.removeWhere((job) => job.id == jobId);
        
        // Remove from saved jobs
        _removeJobFromSavedJobs(jobId);
        
        notifyListeners();
      }

      return success;
    } catch (e) {
      print('Error deleting job: $e');
      return false;
    }
  }

  // Check if a job with a given ID has been deleted
  bool isJobDeleted(String jobId) {
    return _deletedJobIds.contains(jobId);
  }

  // Allow checking if any job from a list of IDs has been deleted
  bool areAnyJobsDeleted(List<String> jobIds) {
    return jobIds.any((id) => _deletedJobIds.contains(id));
  }

  // Convert Job objects to Maps (for job_seeker_home format)
  List<Map<String, dynamic>> getJobsAsMap() {
    // First, filter out deleted jobs from allJobs
    final filteredJobs = allJobs
        .where((job) => !_deletedJobIds.contains(job.id))
        .where((job) => job.status == 'PENDING') // Only include PENDING jobs
        .toList();
    
    return filteredJobs.map((job) {
      try {
        // Base job data that should always be present
        final jobMap = <String, dynamic>{
          'title': job.title,
          'location': job.location,
          'jobType': job.timeType,
          'timeType': job.timeType, // Add both jobType and timeType for compatibility
          'category': job.category,
          'salary': job.getSalary(), // Use the getSalary method to get the appropriate salary
          'description': job.description ?? 'No description available',
          'children': job.children,
          'date': job.date,
          'id': job.id,
          'userId': job.userId,
          'status': job.status,
        };

        // Add optional fields with null checks
        if (job.imagePaths != null && job.imagePaths!.isNotEmpty) {
          jobMap['imagePaths'] = job.imagePaths as Object;
        }

        if (job.workingTime != null) {
          jobMap['workingTime'] = job.workingTime as Object;
        }

        // Add timestamps if available
        if (job.createdAt != null) {
          jobMap['createdAt'] = job.createdAt as Object;
          // Also add a human-readable timePosted
          jobMap['timePosted'] = _getTimeAgo(job.createdAt!);
        } else {
          jobMap['timePosted'] = 'Recently';
        }

        if (job.updatedAt != null) {
          jobMap['updatedAt'] = job.updatedAt as Object;
        }

        // Add salary details based on job type
        if (job.timeType == 'Full time' && job.monthlySalary != null) {
          jobMap['monthlySalary'] = job.monthlySalary as Object;
        } else if ((job.timeType == 'Part time' || job.timeType == 'One Time') && job.hourlySalary != null) {
          jobMap['hourlySalary'] = job.hourlySalary as Object;
        }

        return jobMap;
      } catch (e) {
        print('Error converting job to map: $e for job with title: ${job.title}');
        // Return a minimal valid job map on error
        return {
          'title': job.title,
          'location': job.location,
          'jobType': job.timeType,
          'category': job.category,
          'salary': 0,
          'description': 'Error loading job details',
          'children': job.children,
          'date': job.date,
          'id': job.id,
          'userId': job.userId,
        };
      }
    }).toList();
  }

  // Helper function to get a human-readable time ago string
  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} months ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  // Get jobs filtered by category
  List<Map<String, dynamic>> getJobsByCategory(String category) {
    try {
      final allJobsMap = getJobsAsMap();
      // Note: getJobsAsMap already filters out deleted jobs
      final filteredJobs = allJobsMap.where((job) => job['category'] == category).toList();
      print('Found ${filteredJobs.length} jobs in category: $category');
      return filteredJobs;
    } catch (e) {
      print('Error getting jobs by category: $e');
      return []; // Return empty list on error
    }
  }

  // Get jobs filtered by job type
  List<Map<String, dynamic>> getJobsByType(String jobType) {
    try {
      final allJobsMap = getJobsAsMap();
      // Note: getJobsAsMap already filters out deleted jobs
      final filteredJobs = allJobsMap.where((job) => 
        job['jobType'] == jobType || job['timeType'] == jobType
      ).toList();
      print('Found ${filteredJobs.length} jobs with job type: $jobType');
      return filteredJobs;
    } catch (e) {
      print('Error getting jobs by type: $e');
      return []; // Return empty list on error
    }
  }

  // Get jobs for job recommendations (can be customized later for personalization)
  List<Map<String, dynamic>> getRecommendedJobs() {
    try {
      final allJobsMap = getJobsAsMap();
      // For now, just return all jobs sorted by timestamp (newest first)
      final sortedJobs = List<Map<String, dynamic>>.from(allJobsMap);
      
      // Filter out any jobs that have been deleted
      sortedJobs.removeWhere((job) => 
        job.containsKey('id') && 
        _deletedJobIds.contains(job['id'].toString())
      );
      
      // Sort by createdAt timestamp if available
      sortedJobs.sort((a, b) {
        // Try to get the timestamps
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        
        // If both have timestamps, compare them
        if (aTime != null && bTime != null) {
          return bTime.compareTo(aTime); // Newest first
        }
        // If only one has a timestamp, that one comes first
        else if (aTime != null) {
          return -1;
        }
        else if (bTime != null) {
          return 1;
        }
        // If neither has a timestamp, keep original order
        return 0;
      });
      
      print('Returning ${sortedJobs.length} recommended jobs, sorted by date');
      return sortedJobs;
    } catch (e) {
      print('Error getting recommended jobs: $e');
      return []; // Return empty list on error
    }
  }

  // Get only the current user's jobs
  Future<List<Job>> getCurrentUserJobs() async {
    try {
      return await JobService.getCurrentUserJobs();
    } catch (e) {
      print('Error getting current user jobs: $e');
      return [];
    }
  }

  // Get the current user's jobs as a map
  Future<List<Map<String, dynamic>>> getCurrentUserJobsAsMap() async {
    try {
      final jobs = await getCurrentUserJobs();
      
      // Filter out deleted jobs
      final filteredJobs = jobs.where((job) => !_deletedJobIds.contains(job.id)).toList();

      return filteredJobs.map((job) {
        final jobMap = <String, dynamic>{
          'title': job.title,
          'location': job.location,
          'jobType': job.timeType,
          'timeType': job.timeType, // Add both for compatibility
          'category': job.category,
          'salary': job.timeType == 'Full time' ? (job.monthlySalary ?? 0) : (job.hourlySalary ?? 0),
          'description': job.description ?? 'No description available',
          'children': job.children,
          'date': job.date,
          'id': job.id,
          'userId': job.userId,
        };

        // Add imagePaths if they exist
        if (job.imagePaths != null) {
          jobMap['imagePaths'] = job.imagePaths as Object;
        }

        // Add monthlySalary or hourlySalary directly
        if (job.timeType == 'Full time' && job.monthlySalary != null) {
          jobMap['monthlySalary'] = job.monthlySalary as Object;
        } else if ((job.timeType == 'Part time' || job.timeType == 'One Time') && job.hourlySalary != null) {
          jobMap['hourlySalary'] = job.hourlySalary as Object;
        }

        // Add working time if available
        if (job.workingTime != null) {
          jobMap['workingTime'] = job.workingTime as Object;
        }

        return jobMap;
      }).toList();
    } catch (e) {
      print('Error getting current user jobs as map: $e');
      return [];
    }
  }
} 