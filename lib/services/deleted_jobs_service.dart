import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../services/job_service.dart';
import '../services/database_helper.dart';
import 'package:firebase_auth/firebase_auth.dart';

class DeletedJobsService extends ChangeNotifier {
  // Singleton instance
  static final DeletedJobsService _instance = DeletedJobsService._internal();
  
  // Factory constructor
  factory DeletedJobsService() {
    return _instance;
  }
  
  // Private constructor
  DeletedJobsService._internal() {
    // Load deleted jobs initially
    loadDeletedJobs();
  }
  
  // List to store deleted jobs
  List<Map<String, dynamic>> _deletedJobs = [];
  
  // Database helper for SQLite
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  
  // Firebase Auth for user ID
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;
  
  // Getter for deleted jobs
  List<Map<String, dynamic>> get deletedJobs => _deletedJobs;
  
  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  
  // Load deleted jobs from Firestore and SQLite
  Future<void> loadDeletedJobs() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      print('Loading deleted jobs from both Firestore and SQLite...');
      List<Map<String, dynamic>> mergedJobs = [];
      
      // Get jobs from Firestore
      List<Map<String, dynamic>> firestoreDeletedJobs = [];
      try {
        firestoreDeletedJobs = await JobService.getDeletedJobs();
        print('Loaded ${firestoreDeletedJobs.length} deleted jobs from Firestore');
      } catch (e) {
        print('Error loading deleted jobs from Firestore: $e');
      }
      
      // Get jobs from SQLite if user is logged in
      List<Map<String, dynamic>> formattedSqliteJobs = [];
      if (currentUserId != null) {
        try {
          print('Attempting to load deleted jobs from SQLite for user: $currentUserId');
          final sqliteDeletedJobs = await _databaseHelper.getDeletedJobs(currentUserId!);
          print('Successfully loaded ${sqliteDeletedJobs.length} deleted jobs from SQLite');
          
          // Convert SQLite format to match Firestore format
          formattedSqliteJobs = sqliteDeletedJobs.map((job) {
            // Create a structure similar to Firestore deleted jobs
            return {
              'jobData': job['job_data'],
              'deletedAt': job['deleted_at'],
              'uuid': job['uuid'],
              'fromSQLite': true,
            };
          }).toList();
          
          print('Formatted ${formattedSqliteJobs.length} SQLite deleted jobs');
        } catch (e) {
          print('Error loading deleted jobs from SQLite: $e');
          print('Error details: ${e.toString()}');
        }
      } else {
        print('No current user, skipping SQLite deleted jobs loading');
      }
      
      // Merge jobs from both sources (use a Set to avoid duplicates)
      final Set<String> uniqueJobKeys = {};
      
      // Helper function to generate a unique key for a job
      String generateJobKey(Map<String, dynamic> job) {
        if (job.containsKey('jobData') && job['jobData'] is Map) {
          final jobData = job['jobData'] as Map<String, dynamic>;
          if (jobData.containsKey('id') && jobData['id'] != null) {
            return jobData['id'].toString();
          }
          
          // If no ID, use title and date
          final title = jobData['title'] ?? '';
          final date = jobData['date'] ?? '';
          return '$title|$date';
        }
        return ''; // Empty key as fallback
      }
      
      // Add Firestore jobs first
      print('Adding Firestore jobs to merged list...');
      for (final job in firestoreDeletedJobs) {
        final jobKey = generateJobKey(job);
        if (jobKey.isNotEmpty) {
          uniqueJobKeys.add(jobKey);
          mergedJobs.add(job);
        }
      }
      
      // Add SQLite jobs if not already added
      print('Adding SQLite jobs to merged list...');
      for (final job in formattedSqliteJobs) {
        final jobKey = generateJobKey(job);
        if (jobKey.isNotEmpty && !uniqueJobKeys.contains(jobKey)) {
          uniqueJobKeys.add(jobKey);
          mergedJobs.add(job);
        }
      }
      
      _deletedJobs = mergedJobs;
      print('Final merged deleted jobs count: ${_deletedJobs.length}');
    } catch (e) {
      print('Error in loadDeletedJobs: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Add job to deleted jobs
  Future<bool> addDeletedJob(Map<String, dynamic> job) async {
    try {
      print('DeletedJobsService: Adding job to deleted jobs with title: ${job['title'] ?? 'Unknown'}');
      
      // Save to Firestore and SQLite through JobService.addDeletedJob
      final success = await JobService.addDeletedJob(job);
      
      if (success) {
        print('Successfully added job to deleted jobs collections');
        // Also try to save directly to SQLite for extra assurance
        try {
          if (currentUserId != null) {
            final uuid = await _databaseHelper.insertDeletedJob(
              userId: currentUserId!,
              jobData: job,
            );
            print('Extra confirmation: Saved deleted job to SQLite with UUID: $uuid');
          }
        } catch (e) {
          // Ignore this error as we already tried through JobService
          print('Note: Extra saving to SQLite failed, but that\'s okay: $e');
        }
        
        // Reload deleted jobs list to update UI
        await loadDeletedJobs();
        return true;
      } else {
        print('Failed to add job to deleted jobs collections');
        return false;
      }
    } catch (e) {
      print('Error in DeletedJobsService.addDeletedJob: $e');
      return false;
    }
  }
  
  // Direct method to save job to SQLite deleted jobs
  Future<bool> saveDirectlyToSQLite(Map<String, dynamic> job) async {
    if (currentUserId == null) {
      print('Cannot save to SQLite: No current user');
      return false;
    }
    
    try {
      print('Directly saving job to SQLite deleted_jobs table...');
      
      // Create a clean copy of job data to ensure it can be serialized
      Map<String, dynamic> cleanJobData = {};
      
      // Copy only basic data fields that can be safely serialized
      job.forEach((key, value) {
        if (value is String || value is num || value is bool || 
            value is List<String> || value is Map<String, dynamic>) {
          cleanJobData[key] = value;
        } else if (value == null) {
          // Null values are fine
          cleanJobData[key] = null;
        } else if (value is DateTime) {
          // Convert DateTime to ISO string
          cleanJobData[key] = value.toIso8601String();
        } else if (value.toString() != 'Instance of \'...\'') {
          // If it has a reasonable toString implementation, save as string
          cleanJobData[key] = value.toString();
        }
        // Skip any other types that might cause issues
      });
      
      // Ensure essential fields
      if (!cleanJobData.containsKey('id') || cleanJobData['id'] == null) {
        cleanJobData['id'] = DateTime.now().millisecondsSinceEpoch.toString();
      }
      if (!cleanJobData.containsKey('title') || cleanJobData['title'] == null) {
        cleanJobData['title'] = 'Untitled Job';
      }
      
      // Test if it's serializable
      try {
        json.encode(cleanJobData); // This will throw an error if not serializable
      } catch (jsonError) {
        print('Warning: Job data not serializable after cleaning, creating simplified version: $jsonError');
        // Create a simplified version with just the essential fields
        cleanJobData = {
          'id': cleanJobData['id'],
          'title': cleanJobData['title'],
          'date': cleanJobData['date'] ?? DateTime.now().toString(),
          'timeType': cleanJobData['timeType'] ?? 'Unknown',
          'location': cleanJobData['location'] ?? 'Unknown',
          'description': cleanJobData['description'] ?? 'No description',
        };
      }
      
      final uuid = await _databaseHelper.insertDeletedJob(
        userId: currentUserId!,
        jobData: cleanJobData,
      );
      print('SUCCESS: Directly saved job to SQLite with UUID: $uuid');
      
      // Reload to update UI
      await loadDeletedJobs();
      return true;
    } catch (e) {
      print('ERROR directly saving to SQLite: $e');
      
      // Try with a minimal job object as a last resort
      try {
        print('Trying again with a minimal job object...');
        Map<String, dynamic> minimalJobData = {
          'id': job['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
          'title': job['title'] ?? 'Untitled Job',
          'deleted_at': DateTime.now().toString(),
        };
        
        final uuid = await _databaseHelper.insertDeletedJob(
          userId: currentUserId!,
          jobData: minimalJobData,
        );
        print('SUCCESS on second attempt: Minimal job saved to SQLite with UUID: $uuid');
        
        // Reload to update UI
        await loadDeletedJobs();
        return true;
      } catch (e2) {
        print('ERROR: Second attempt also failed: ${e2.toString()}');
        return false;
      }
    }
  }
  
  // Get formatted date string from timestamp
  String getFormattedDate(Map<String, dynamic> job) {
    try {
      print('Getting formatted date for job with keys: ${job.keys.toList()}');
      
      // Check for deletedAt field (Firestore format)
      if (job.containsKey('deletedAt') && job['deletedAt'] != null) {
        final timestamp = job['deletedAt'];
        print('Found deletedAt with type: ${timestamp.runtimeType}');
        
        if (timestamp is DateTime) {
          return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
        } else if (timestamp?.toDate != null) {
          final date = timestamp.toDate();
          return '${date.day}/${date.month}/${date.year}';
        } else if (timestamp is String) {
          // Handle SQLite date string format (YYYY-MM-DD HH:MM:SS)
          try {
            final date = DateTime.parse(timestamp);
            return '${date.day}/${date.month}/${date.year}';
          } catch (e) {
            return timestamp; // Return the string as is if parsing fails
          }
        }
      }
      
      // Check for deleted_at field (SQLite format)
      if (job.containsKey('deleted_at') && job['deleted_at'] != null) {
        final timestamp = job['deleted_at'];
        print('Found deleted_at with type: ${timestamp.runtimeType}');
        
        if (timestamp is DateTime) {
          return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
        } else if (timestamp is String) {
          // Handle SQLite date string format (YYYY-MM-DD HH:MM:SS)
          try {
            final date = DateTime.parse(timestamp);
            return '${date.day}/${date.month}/${date.year}';
          } catch (e) {
            return timestamp; // Return the string as is if parsing fails
          }
        }
      }
      
      // For job data inside the deletedJob
      Map<String, dynamic>? jobData = _extractJobData(job);
      if (jobData != null) {
        // Check for date field in jobData
        if (jobData.containsKey('date')) {
          return jobData['date'];
        }
        
        // Check for deletedAt or deleted_at in jobData
        if (jobData.containsKey('deletedAt')) {
          final timestamp = jobData['deletedAt'];
          if (timestamp is DateTime) {
            return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
          } else if (timestamp is String) {
            try {
              final date = DateTime.parse(timestamp);
              return '${date.day}/${date.month}/${date.year}';
            } catch (e) {
              return timestamp;
            }
          }
        }
        
        if (jobData.containsKey('deleted_at')) {
          final timestamp = jobData['deleted_at'];
          if (timestamp is DateTime) {
            return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
          } else if (timestamp is String) {
            try {
              final date = DateTime.parse(timestamp);
              return '${date.day}/${date.month}/${date.year}';
            } catch (e) {
              return timestamp;
            }
          }
        }
      }
      
      // Try direct access as fallback
      if (job.containsKey('date')) {
        return job['date'];
      }
      
      // If all else fails, return current date
      final now = DateTime.now();
      return '${now.day}/${now.month}/${now.year}';
    } catch (e) {
      print('Error formatting date: $e');
      // Return current date as fallback
      final now = DateTime.now();
      return '${now.day}/${now.month}/${now.year}';
    }
  }
  
  // Get job title from deleted job
  String getJobTitle(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null && jobData.containsKey('title')) {
        return jobData['title'];
      }
      
      // Try direct access as fallback
      if (job.containsKey('title')) {
        return job['title'];
      }
      
      return 'Unknown Job';
    } catch (e) {
      print('Error getting job title: $e');
      return 'Unknown Job';
    }
  }
  
  // Get job type from deleted job
  String getJobType(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null && jobData.containsKey('timeType')) {
        return jobData['timeType'];
      }
      
      // Try direct access as fallback
      if (job.containsKey('timeType')) {
        return job['timeType'];
      }
      
      return 'Unknown';
    } catch (e) {
      print('Error getting job type: $e');
      return 'Unknown';
    }
  }
  
  // Helper method to extract job data from different formats
  Map<String, dynamic>? _extractJobData(Map<String, dynamic> job) {
    // Debug print to see job structure
    print('Extracting job data from job with keys: ${job.keys.toList()}');
    
    // Check for jobData field
    if (job.containsKey('jobData')) {
      if (job['jobData'] is Map) {
        return job['jobData'] as Map<String, dynamic>;
      } else if (job['jobData'] is String) {
        // Try to parse JSON string
        try {
          final parsed = json.decode(job['jobData'] as String);
          if (parsed is Map) {
            return parsed as Map<String, dynamic>;
          }
        } catch (e) {
          print('Error parsing jobData string: $e');
        }
      }
    }
    
    // Check for job_data field (alternative naming)
    if (job.containsKey('job_data')) {
      if (job['job_data'] is Map) {
        return job['job_data'] as Map<String, dynamic>;
      } else if (job['job_data'] is String) {
        // Try to parse JSON string
        try {
          final parsed = json.decode(job['job_data'] as String);
          if (parsed is Map) {
            return parsed as Map<String, dynamic>;
          }
        } catch (e) {
          print('Error parsing job_data string: $e');
        }
      }
    }
    
    // Check if the job itself contains the necessary fields
    // This is a heuristic to determine if the job object itself is the job data
    final jobDataFields = ['title', 'category', 'timeType', 'description', 'location'];
    int fieldsFound = 0;
    
    for (final field in jobDataFields) {
      if (job.containsKey(field)) {
        fieldsFound++;
      }
    }
    
    // If we found at least 2 job data fields, consider the job itself as job data
    if (fieldsFound >= 2) {
      return job;
    }
    
    return null;
  }
  
  // Get job category from deleted job
  String getJobCategory(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null && jobData.containsKey('category')) {
        return jobData['category'];
      }
      
      // Try direct access as fallback
      if (job.containsKey('category')) {
        return job['category'];
      }
      
      return 'Unknown';
    } catch (e) {
      print('Error getting job category: $e');
      return 'Unknown';
    }
  }
  
  // Get job location from deleted job
  String getJobLocation(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null && jobData.containsKey('location')) {
        return jobData['location'];
      }
      
      // Try direct access as fallback
      if (job.containsKey('location')) {
        return job['location'];
      }
      
      return 'Unknown location';
    } catch (e) {
      print('Error getting job location: $e');
      return 'Unknown location';
    }
  }
  
  // Get job description or children info from deleted job
  String getJobDescription(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null) {
        if (jobData.containsKey('children')) {
          return jobData['children'];
        } else if (jobData.containsKey('description')) {
          final description = jobData['description'];
          if (description is String && description.isNotEmpty) {
            // Return the first sentence or up to 100 characters
            final firstSentence = description.split('.').first;
            return firstSentence.length > 100 
                ? '${firstSentence.substring(0, 100)}...' 
                : firstSentence;
          }
        }
      }
      
      // Try direct access as fallback
      if (job.containsKey('description')) {
        final description = job['description'];
        if (description is String && description.isNotEmpty) {
          final firstSentence = description.split('.').first;
          return firstSentence.length > 100 
              ? '${firstSentence.substring(0, 100)}...' 
              : firstSentence;
        }
      }
      
      return 'No description available';
    } catch (e) {
      print('Error getting job description: $e');
      return 'No description available';
    }
  }
  
  // Get salary from deleted job
  String getJobSalary(Map<String, dynamic> job) {
    try {
      Map<String, dynamic>? jobData = _extractJobData(job);
      
      if (jobData != null) {
        // Check if it's full-time (monthly) or part-time/one-time (hourly)
        final isFullTime = jobData['timeType'] == 'Full time';
        
        if (isFullTime && jobData.containsKey('monthlySalary')) {
          return 'RM ${jobData['monthlySalary']}/month';
        } else if (jobData.containsKey('hourlySalary')) {
          return 'RM ${jobData['hourlySalary']}/hour';
        }
      }
      
      // Try direct access as fallback
      if (job.containsKey('monthlySalary')) {
        return 'RM ${job['monthlySalary']}/month';
      } else if (job.containsKey('hourlySalary')) {
        return 'RM ${job['hourlySalary']}/hour';
      }
      
      return 'Salary not specified';
    } catch (e) {
      print('Error getting job salary: $e');
      return 'Salary not specified';
    }
  }
  
  // Debug method to check SQLite connectivity and functionality
  Future<Map<String, dynamic>> debugSqliteConnection() async {
    Map<String, dynamic> results = {
      'success': false,
      'sqliteWorks': false,
      'totalDeletedJobs': 0,
      'errors': [],
      'details': {},
    };
    
    if (currentUserId == null) {
      results['errors'].add('No current user');
      return results;
    }
    
    try {
      // Test SQLite connection
      try {
        // Try to get the database
        print('Testing SQLite connection...');
        await _databaseHelper.database;
        results['sqliteWorks'] = true;
        results['details']['database'] = 'Connection successful';
      } catch (e) {
        results['errors'].add('Database connection error: $e');
        return results;
      }
      
      // Test reading deleted jobs
      try {
        print('Testing reading from deleted_jobs table...');
        final sqliteDeletedJobs = await _databaseHelper.getDeletedJobs(currentUserId!);
        results['totalDeletedJobs'] = sqliteDeletedJobs.length;
        results['details']['read'] = 'Successfully read ${sqliteDeletedJobs.length} jobs';
        
        // Include first job data in results if available
        if (sqliteDeletedJobs.isNotEmpty) {
          final firstJob = sqliteDeletedJobs.first;
          results['details']['sampleJob'] = {
            'uuid': firstJob['uuid'],
            'user_id': firstJob['user_id'],
            'deleted_at': firstJob['deleted_at'],
            'job_data_type': firstJob['job_data'] is Map ? 'Map' : 
                             firstJob['job_data'] is String ? 'String' : 
                             firstJob['job_data'].runtimeType.toString(),
          };
        }
      } catch (e) {
        results['errors'].add('Reading from deleted_jobs failed: $e');
      }
      
      // Test writing a test job
      try {
        print('Testing writing to deleted_jobs table...');
        final testJobData = {
          'id': 'test_${DateTime.now().millisecondsSinceEpoch}',
          'title': 'Debug Test Job',
          'description': 'This is a test job created for debugging',
          'date': DateTime.now().toString(),
          'timeType': 'Debug',
          'created_at': DateTime.now().toString(),
        };
        
        final uuid = await _databaseHelper.insertDeletedJob(
          userId: currentUserId!,
          jobData: testJobData,
        );
        
        results['details']['write'] = 'Successfully wrote test job with UUID: $uuid';
      } catch (e) {
        results['errors'].add('Writing to deleted_jobs failed: $e');
      }
      
      // Overall success
      results['success'] = results['errors'].isEmpty;
      
      return results;
    } catch (e) {
      results['errors'].add('General error in debug: $e');
      return results;
    }
  }
}