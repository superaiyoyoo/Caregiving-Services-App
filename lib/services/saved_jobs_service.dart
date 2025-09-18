import 'package:flutter/material.dart';
import 'job_service.dart';
import 'database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SavedJobsService extends ChangeNotifier {
  static final SavedJobsService _instance = SavedJobsService._internal();
  factory SavedJobsService() => _instance;
  
  List<Map<String, dynamic>> _savedJobs = [];
  bool _isLoading = false;
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;
  
  SavedJobsService._internal() {
    // Load saved jobs from Firestore on initialization
    loadSavedJobs();
  }

  List<Map<String, dynamic>> get savedJobs => List.unmodifiable(_savedJobs);
  
  // Load saved jobs from Firestore and SQLite
  Future<void> loadSavedJobs() async {
    if (_isLoading) return;
    
    try {
      _isLoading = true;
      
      // Get saved jobs from Firestore
      final firestoreSavedJobs = await JobService.getSavedJobs();
      
      // Get saved jobs from SQLite if user is logged in
      if (currentUserId != null) {
        try {
          final sqliteSavedJobs = await _databaseHelper.getSavedJobs(currentUserId!);
          
          // Convert SQLite format to match Firestore format
          final formattedSqliteJobs = sqliteSavedJobs.map((job) {
            return job['job_data'] as Map<String, dynamic>;
          }).toList();
          
          // Merge jobs from both sources (use a Set to avoid duplicates)
          final Set<String> uniqueJobKeys = {};
          final List<Map<String, dynamic>> mergedJobs = [];
          
          // Add Firestore jobs first
          for (final job in firestoreSavedJobs) {
            final jobKey = _generateJobKey(job);
            uniqueJobKeys.add(jobKey);
            mergedJobs.add(job);
          }
          
          // Add SQLite jobs if not already added
          for (final job in formattedSqliteJobs) {
            final jobKey = _generateJobKey(job);
            if (!uniqueJobKeys.contains(jobKey)) {
              uniqueJobKeys.add(jobKey);
              mergedJobs.add(job);
            }
          }
          
          // Update local list with merged jobs
          _savedJobs = mergedJobs;
        } catch (e) {
          print('Error loading saved jobs from SQLite: $e');
          // Fall back to just Firestore data
          _savedJobs = firestoreSavedJobs;
        }
      } else {
        // Update local list with just Firestore data
        _savedJobs = firestoreSavedJobs;
      }
      
      // Notify listeners
      notifyListeners();
    } catch (e) {
      print('Error loading saved jobs: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<void> addJob(Map<String, dynamic> job) async {
    // Generate a unique key for comparing jobs
    final jobKey = _generateJobKey(job);
    
    // Check if already in local list
    if (!_savedJobs.any((j) => _generateJobKey(j) == jobKey)) {
      // Make a copy of the job to avoid modifying the original
      final jobCopy = Map<String, dynamic>.from(job);
      
      // Add to local list first for immediate UI update
      _savedJobs.add(jobCopy);
      notifyListeners();
      
      // Then save to Firestore
      try {
        await JobService.saveJobAsFavorite(jobCopy);
        
        // Also save to SQLite if user is logged in
        if (currentUserId != null) {
          try {
            // Make a separate copy for SQLite to handle Firestore timestamps
            final sqliteJobCopy = Map<String, dynamic>.from(jobCopy);
            
            // Handle Firestore timestamps for SQLite
            if (sqliteJobCopy.containsKey('savedAt') && sqliteJobCopy['savedAt'] != null) {
              if (sqliteJobCopy['savedAt'].runtimeType.toString().contains('Timestamp')) {
                // Convert Firestore timestamp to string
                sqliteJobCopy['savedAt'] = DateTime.now().toIso8601String();
              }
            } else {
              sqliteJobCopy['savedAt'] = DateTime.now().toIso8601String();
            }
            
            // Remove any complex objects that can't be serialized to JSON
            sqliteJobCopy.forEach((key, value) {
              if (value != null && 
                  !(value is String) && 
                  !(value is num) && 
                  !(value is bool) && 
                  !(value is List) && 
                  !(value is Map)) {
                sqliteJobCopy[key] = value.toString();
              }
            });
            
            String uuid = await _databaseHelper.insertSavedJob(
              userId: currentUserId!,
              jobData: sqliteJobCopy,
            );
            print('Job saved to SQLite successfully with UUID: $uuid');
          } catch (e) {
            print('Error saving job to SQLite: $e');
            print('Error details: ${e.toString()}');
            // No need to remove from local list as we already saved to Firestore
          }
        }
      } catch (e) {
        print('Error saving job as favorite to Firestore: $e');
        // Try to save to SQLite anyway if Firestore fails
        if (currentUserId != null) {
          try {
            // Make a separate copy for SQLite
            final sqliteJobCopy = Map<String, dynamic>.from(jobCopy);
            
            // Set current date as savedAt
            sqliteJobCopy['savedAt'] = DateTime.now().toIso8601String();
            
            // Remove any complex objects that can't be serialized
            sqliteJobCopy.forEach((key, value) {
              if (value != null && 
                  !(value is String) && 
                  !(value is num) && 
                  !(value is bool) && 
                  !(value is List) && 
                  !(value is Map)) {
                sqliteJobCopy[key] = value.toString();
              }
            });
            
            String uuid = await _databaseHelper.insertSavedJob(
              userId: currentUserId!,
              jobData: sqliteJobCopy,
            );
            print('Job saved to SQLite successfully with UUID: $uuid (Firestore failed)');
            // Keep job in local list as we saved to SQLite
            return;
          } catch (sqliteError) {
            print('Error saving job to SQLite: $sqliteError');
            print('Error details: ${sqliteError.toString()}');
          }
        }
        
        // Remove from local list if both Firestore and SQLite failed
        _savedJobs.removeWhere((j) => _generateJobKey(j) == jobKey);
        notifyListeners();
      }
    }
  }

  Future<void> removeJob(Map<String, dynamic> job) async {
    // Generate a unique key for comparing jobs
    final jobKey = _generateJobKey(job);
    
    // Remove from local list first for immediate UI update
    _savedJobs.removeWhere((j) => _generateJobKey(j) == jobKey);
    notifyListeners();
    
    bool firestoreSuccess = true;
    bool sqliteSuccess = true;
    
    // Then remove from Firestore
    try {
      await JobService.removeJobFromFavorites(job);
    } catch (e) {
      print('Error removing job from Firestore favorites: $e');
      firestoreSuccess = false;
    }
    
    // Also remove from SQLite if user is logged in
    if (currentUserId != null) {
      try {
        // Get all saved jobs from SQLite
        final sqliteSavedJobs = await _databaseHelper.getSavedJobs(currentUserId!);
        
        // Find the job in SQLite with matching key
        for (final sqliteJob in sqliteSavedJobs) {
          final jobData = sqliteJob['job_data'] as Map<String, dynamic>;
          if (_generateJobKey(jobData) == jobKey) {
            // Delete using the UUID
            await _databaseHelper.deleteSavedJob(
              userId: currentUserId!,
              jobUuid: sqliteJob['uuid'] as String,
            );
            break;
          }
        }
      } catch (e) {
        print('Error removing job from SQLite: $e');
        sqliteSuccess = false;
      }
    }
    
    // If both removals failed, add back to local list
    if (!firestoreSuccess && !sqliteSuccess) {
      if (!_savedJobs.any((j) => _generateJobKey(j) == jobKey)) {
        _savedJobs.add(job);
        notifyListeners();
      }
    }
  }
  
  // Remove a job using its ID (used when a job is deleted from Firestore)
  Future<void> removeJobById(String jobId) async {
    print('SavedJobsService: Removing job with ID: $jobId');
    
    // Check if the job exists in saved jobs
    List<Map<String, dynamic>> jobsToRemove = [];
    for (final job in _savedJobs) {
      if (job.containsKey('id') && job['id'] == jobId) {
        jobsToRemove.add(job);
      }
    }
    
    if (jobsToRemove.isEmpty) {
      print('SavedJobsService: No saved job found with ID: $jobId');
      return;
    }
    
    print('SavedJobsService: Found ${jobsToRemove.length} saved jobs with ID: $jobId');
    
    // Remove each matching job
    for (final job in jobsToRemove) {
      await removeJob(job);
    }
  }

  // Generate a unique key for comparing jobs
  String _generateJobKey(Map<String, dynamic> job) {
    // If job has an ID, use that as it's most reliable
    if (job.containsKey('id') && job['id'] != null) {
      return job['id'].toString();
    }
    
    // Otherwise use a combination of title and date
    final title = job['title'] ?? '';
    final date = job['date'] ?? '';
    return '$title|$date';
  }

  // Non-async version for UI components that can't handle async
  bool isSaved(Map<String, dynamic> job) {
    // Generate a unique key for comparing jobs
    final jobKey = _generateJobKey(job);
    
    // Check only local list for immediate response in UI
    return _savedJobs.any((j) => _generateJobKey(j) == jobKey);
  }
  
  // Async version for operations that can wait
  Future<bool> isSavedAsync(Map<String, dynamic> job) async {
    // Check local list first for immediate response
    if (isSaved(job)) return true;
    
    // If not in local list, check both Firestore and SQLite
    try {
      bool isInFirestore = false;
      bool isInSqlite = false;
      
      // Check Firestore
      isInFirestore = await JobService.isJobSaved(job);
      
      // Check SQLite if user is logged in
      if (currentUserId != null) {
        try {
          final jobKey = _generateJobKey(job);
          isInSqlite = await _databaseHelper.isJobSaved(
            userId: currentUserId!,
            jobId: jobKey,
          );
        } catch (e) {
          print('Error checking if job is saved in SQLite: $e');
        }
      }
      
      // If found in either source but not in local list, add it to local list
      if ((isInFirestore || isInSqlite) && !isSaved(job)) {
        // Make a copy of the job
        final jobCopy = Map<String, dynamic>.from(job);
        _savedJobs.add(jobCopy);
        notifyListeners();
      }
      
      return isInFirestore || isInSqlite;
    } catch (e) {
      print('Error checking if job is saved: $e');
      return false;
    }
  }
}