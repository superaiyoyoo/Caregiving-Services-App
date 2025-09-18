import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../Screens/find_job_screen.dart';
import '../services/storage_service.dart';
import '../services/database_helper.dart'; // Add this import
import 'dart:async'; // Add this import for StreamController

class JobService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  final StorageService _storageService = StorageService();
  static final DatabaseHelper _databaseHelper = DatabaseHelper();
  
  // Collection names
  static const String _jobsCollection = 'jobs'; // Legacy collection
  static const String _usersCollection = 'users'; // Users collection
  static const String _postJobsSubcollection = 'postJobs'; // New subcollection
  static const String _savedJobsCollection = 'savedJobs';
  static const String _deletedJobsCollection = 'deletedJobs'; // This will be removed
  static const String _defaultUserID = 'default_user'; // For preset jobs

  // Stream controller to notify when job count changes
  static final StreamController<bool> _jobCountChangedController = StreamController<bool>.broadcast();
  static Stream<bool> get jobCountChanged => _jobCountChangedController.stream;

  // Notify listeners that job count has changed
  static void notifyJobCountChanged() {
    _jobCountChangedController.add(true);
  }

  // Get current user ID
  static String? get currentUserId => _auth.currentUser?.uid;

  // Make sure the user/postJobs subcollection structure exists 
  static Future<bool> ensureUserStructureExists() async {
    try {
      if (currentUserId == null) return false;
      
      // First, ensure user document exists in users collection
      await _firestore.collection(_usersCollection).doc(currentUserId).set({
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      // Then create a temporary document in the users/userId/postJobs subcollection if needed
      final QuerySnapshot existingUserJobs = await _firestore
          .collection(_usersCollection)
          .doc(currentUserId)
          .collection(_postJobsSubcollection)
          .limit(1)
          .get();
      
      // If no documents exist, create a temporary placeholder to initialize the subcollection
      if (existingUserJobs.docs.isEmpty) {
        print('Creating temporary placeholder document to initialize users subcollection');
        final placeholderRef = _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
            
        await placeholderRef.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'temporary': true,
          'note': 'This temporary document initializes the subcollection and will be deleted immediately'
        });
        
        // Delete the placeholder immediately (the subcollection will remain)
        await placeholderRef.delete();
        print('Users subcollection initialized and placeholder removed');
      }
      
      // Also ensure the structure exists in jobs collection
      try {
        // Ensure jobs/userId document exists
        await _firestore.collection(_jobsCollection).doc(currentUserId).set({
          'lastActive': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        // Check if jobs/userId/postJobs subcollection exists
        final QuerySnapshot existingJobsCollectionJobs = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .limit(1)
            .get();
        
        // If no documents exist, create a temporary placeholder
        if (existingJobsCollectionJobs.docs.isEmpty) {
          print('Creating temporary placeholder document to initialize jobs subcollection');
          final jobsPlaceholderRef = _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
              
          await jobsPlaceholderRef.set({
            'isPlaceholder': true,
            'createdAt': FieldValue.serverTimestamp(),
            'temporary': true,
            'note': 'This temporary document initializes the subcollection and will be deleted immediately'
          });
          
          // Delete the placeholder immediately
          await jobsPlaceholderRef.delete();
          print('Jobs subcollection initialized and placeholder removed');
        }
      } catch (e) {
        print('Error ensuring jobs collection structure: $e');
        // Continue since we at least created the users collection structure
      }
      
      return true;
    } catch (e) {
      print('Error ensuring user structure exists: $e');
      return false;
    }
  }

  // Save a new job to Firestore using the new structure
  static Future<bool> saveJob(Job job) async {
    try {
      if (currentUserId == null) {
        print('Error: currentUserId is null. Cannot save job.');
        return false;
      }
      
      // Ensure the user structure exists first
      bool structureReady = await ensureUserStructureExists();
      if (!structureReady) {
        print('Failed to ensure user structure exists, but will try to save anyway');
      }
      
      // Prepare job data
      final jobData = job.toJson();
      
      // Add metadata
      jobData['userId'] = currentUserId;
      jobData['createdAt'] = FieldValue.serverTimestamp();
      jobData['updatedAt'] = FieldValue.serverTimestamp();
      
      // Remove any ID fields that might be in the job data
      if (jobData.containsKey('id')) {
        jobData.remove('id');
      }
      if (jobData.containsKey('docId')) {
        jobData.remove('docId');
      }
      if (jobData.containsKey('userJobPath')) {
        jobData.remove('userJobPath');
      }
      
      print('Attempting to save job: ${job.title}');
      print('Saving to userId: $currentUserId');
      
      String? docId;
      
      try {
        // Try to save to users/userId/postJobs subcollection first
        print('Attempting to save to users subcollection first...');
        DocumentReference subJobRef = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .add(jobData);
        
        docId = subJobRef.id;
        print('Successfully saved job to users subcollection with ID: $docId');
        
        // Also save to legacy collection with the same structure: jobs/userId/postJobs
        print('Saving to legacy collection with new structure...');
        
        try {
          // Ensure the jobs/userId document exists
          await _firestore.collection(_jobsCollection).doc(currentUserId).set({
            'lastUpdated': FieldValue.serverTimestamp()
          }, SetOptions(merge: true));
          
          // Add to jobs/userId/postJobs subcollection with the same ID
          await _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(docId)
              .set(jobData);
              
          print('Successfully saved job to legacy collection with new structure');
        } catch (legacyError) {
          print('Error saving to legacy collection: $legacyError');
          // Continue since we already saved to the users subcollection
        }
        
        // Save to SQLite
        try {
          print('Saving job to SQLite...');
          // Replace Firestore timestamp with a string date
          final jobDataForSQLite = Map<String, dynamic>.from(jobData);
          jobDataForSQLite['createdAt'] = DateTime.now().toIso8601String();
          jobDataForSQLite['updatedAt'] = DateTime.now().toIso8601String();
          jobDataForSQLite['docId'] = docId; // Keep the Firestore document ID for SQLite
          
          String uuid = await _databaseHelper.insertPostedJob(
            userId: currentUserId!,
            jobData: jobDataForSQLite,
          );
          print('Successfully saved job to SQLite with UUID: $uuid');
        } catch (sqliteError) {
          print('Error saving job to SQLite: $sqliteError');
          // Continue since we've saved to Firestore already
        }
        
        // Notify that job count has changed
        notifyJobCountChanged();
        return true;
      } catch (subError) {
        print('Error saving to users subcollection: $subError');
        print('This is likely a security rules issue - falling back to legacy collection only');
        
        // Fallback to legacy collection with new structure
        try {
          print('Trying to save to legacy collection as fallback');
          
          // Ensure the jobs/userId document exists
          await _firestore.collection(_jobsCollection).doc(currentUserId).set({
            'lastUpdated': FieldValue.serverTimestamp()
          }, SetOptions(merge: true));
          
          // Add to jobs/userId/postJobs subcollection
          DocumentReference legacyJobRef = await _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .add(jobData);
              
          docId = legacyJobRef.id;
          print('Successfully saved job to legacy collection as fallback with ID: $docId');
          
          // Try to save to SQLite even if Firestore users collection failed
          try {
            print('Saving job to SQLite as fallback...');
            // Replace Firestore timestamp with a string date
            final jobDataForSQLite = Map<String, dynamic>.from(jobData);
            jobDataForSQLite['createdAt'] = DateTime.now().toIso8601String();
            jobDataForSQLite['updatedAt'] = DateTime.now().toIso8601String();
            jobDataForSQLite['docId'] = docId; // Save Firestore document ID
            
            String uuid = await _databaseHelper.insertPostedJob(
              userId: currentUserId!,
              jobData: jobDataForSQLite,
            );
            print('Successfully saved job to SQLite as fallback with UUID: $uuid');
          } catch (sqliteError) {
            print('Error saving job to SQLite as fallback: $sqliteError');
            // Continue since we've saved to Firestore already
          }
          
          // Notify that job count has changed
          notifyJobCountChanged();
          return true;
        } catch (e) {
          print('Error saving to legacy collection: $e');
          
          // Last resort: Try to save only to SQLite if both Firestore methods failed
          try {
            print('Attempting to save to SQLite only as last resort...');
            // Replace Firestore timestamp with a string date
            final jobDataForSQLite = Map<String, dynamic>.from(jobData);
            jobDataForSQLite['createdAt'] = DateTime.now().toIso8601String();
            jobDataForSQLite['updatedAt'] = DateTime.now().toIso8601String();
            
            String uuid = await _databaseHelper.insertPostedJob(
              userId: currentUserId!,
              jobData: jobDataForSQLite,
            );
            
            print('Successfully saved job to SQLite only with UUID: $uuid');
            // Don't notify job count changed since we're only saving to SQLite
            return true;
          } catch (sqliteError) {
            print('Error saving job to SQLite as last resort: $sqliteError');
            return false;
          }
        }
      }
    } catch (e) {
      print('Error saving job: $e');
      return false;
    }
  }

  // Get all jobs from Firestore (from all users' subcollections)
  static Future<List<Job>> getAllJobs() async {
    try {
      List<Job> allJobs = [];
      
      print('Fetching all users from the users collection...');
      final usersSnapshot = await _firestore.collection(_usersCollection).get();
      
      if (usersSnapshot.docs.isEmpty) {
        print('Warning: No users found in users collection');
      } else {
        print('Found ${usersSnapshot.docs.length} users in users collection');
      }
      
      // For each user, get their postJobs subcollection
      int userJobsCount = 0;
      for (var userDoc in usersSnapshot.docs) {
        try {
          final userId = userDoc.id;
          final jobsSnapshot = await _firestore
              .collection(_usersCollection)
              .doc(userId)
              .collection(_postJobsSubcollection)
              .orderBy('updatedAt', descending: true)
              .get();
      
          // Convert each document to a Job object and add to the list
          for (var doc in jobsSnapshot.docs) {
            Map<String, dynamic> data = doc.data();
            
            // Only include jobs with status "PENDING" or no status (default to PENDING)
            String status = data['status'] ?? 'PENDING';
            if (status == 'PENDING') {
              allJobs.add(_createJob(data, doc.id, userId));
              userJobsCount++;
            }
          }
          
          if (jobsSnapshot.docs.isNotEmpty) {
            print('Added PENDING jobs from user $userId (users collection)');
          }
        } catch (e) {
          print('Error getting jobs for user ${userDoc.id} from users collection: $e');
          // Continue with next user
        }
      }
      
      if (userJobsCount == 0) {
        print('Warning: No PENDING jobs found in any users subcollections');
      }
      
      // Also get jobs from the jobs collection for completeness
      print('Fetching all users from the jobs collection...');
      final jobsCollectionUsersSnapshot = await _firestore.collection(_jobsCollection).get();
      
      if (jobsCollectionUsersSnapshot.docs.isEmpty) {
        print('Warning: No users found in jobs collection');
      } else {
        print('Found ${jobsCollectionUsersSnapshot.docs.length} users in jobs collection');
      }
      
      // For each user in jobs collection, get their postJobs
      int jobCollectionCount = 0;
      for (var userDoc in jobsCollectionUsersSnapshot.docs) {
        try {
          final userId = userDoc.id;
          final jobsSnapshot = await _firestore
              .collection(_jobsCollection)
              .doc(userId)
              .collection(_postJobsSubcollection)
              .orderBy('updatedAt', descending: true)
              .get();
      
          // Add jobs that aren't already in the list (based on ID)
          for (var doc in jobsSnapshot.docs) {
            Map<String, dynamic> data = doc.data();
            
            // Only include jobs with status "PENDING" or no status (default to PENDING)
            String status = data['status'] ?? 'PENDING';
            if (status != 'PENDING') {
              continue; // Skip non-PENDING jobs
            }
            
            // Check if this job is already in the list (could be from users collection)
            bool jobExists = allJobs.any((job) => job.id == doc.id && job.userId == userId);
            
            if (!jobExists) {
              allJobs.add(_createJob(data, doc.id, userId));
              jobCollectionCount++;
            }
          }
          
          if (jobsSnapshot.docs.isNotEmpty) {
            print('Added unique PENDING jobs from user $userId (jobs collection)');
          }
        } catch (e) {
          print('Error getting jobs for user ${userDoc.id} from jobs collection: $e');
          // Continue with next user
        }
      }
      
      if (jobCollectionCount == 0 && userJobsCount == 0) {
        print('Warning: No PENDING jobs found in any collection - returning empty list');
        return [];
      }
      
      // Sort all jobs by updated timestamp (newest first)
      allJobs.sort((a, b) {
        final DateTime aDate = a.updatedAt ?? DateTime.now();
        final DateTime bDate = b.updatedAt ?? DateTime.now();
        return bDate.compareTo(aDate);
      });
      
      print('Total PENDING jobs retrieved from all collections: ${allJobs.length}');
      return allJobs;
    } catch (e) {
      print('Error getting all jobs from Firestore: $e');
      return [];
    }
  }
  
  // Get current user's jobs from Firestore (from subcollection)
  static Future<List<Job>> getCurrentUserJobs() async {
    try {
      if (currentUserId == null) return [];
      
      List<Job> userJobs = [];
      
      // Get from the users/userId/postJobs subcollection
      try {
        final snapshot = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .orderBy('updatedAt', descending: true)
            .get();
        
        // Convert each document to a Job object and add to the list
        for (var doc in snapshot.docs) {
          Map<String, dynamic> data = doc.data();
          
          // Only include jobs with status "PENDING" or no status (default to PENDING)
          // String status = data['status'] ?? 'PENDING';
          // if (status == 'PENDING') {
          //   userJobs.add(_createJob(data, doc.id, currentUserId!));
          // }

          userJobs.add(_createJob(data, doc.id, currentUserId!));
        }
        
        print('Found ${userJobs.length} PENDING jobs in users collection for current user');
        return userJobs;
      } catch (e) {
        print('Error getting user jobs from users subcollection: $e');
        // Continue to try the jobs collection as fallback
      }
      
      // Fallback to jobs/userId/postJobs subcollection if users subcollection fails
      try {
        print('Trying jobs collection subcollection as fallback...');
        final snapshot = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .orderBy('updatedAt', descending: true)
            .get();
        
        // Convert each document to a Job object and add to the list
        for (var doc in snapshot.docs) {
          Map<String, dynamic> data = doc.data();
          
          // Only include jobs with status "PENDING" or no status (default to PENDING)
          String status = data['status'] ?? 'PENDING';
          if (status == 'PENDING') {
            userJobs.add(_createJob(data, doc.id, currentUserId!));
          }
        }
        
        print('Found ${userJobs.length} PENDING jobs in jobs collection for current user');
        return userJobs;
      } catch (fallbackError) {
        print('Error getting user jobs from jobs subcollection: $fallbackError');
        return [];
      }
    } catch (e) {
      print('Error getting current user jobs: $e');
      return [];
    }
  }

  // Delete a job
  static Future<bool> deleteJob(String jobId) async {
    try {
      if (currentUserId == null) return false;
      
      print('Starting job deletion process for jobId: $jobId');
      
      // First try to get job data to check status
      Map<String, dynamic>? jobData;
      bool isPending = false;
      
      try {
        final userJobDoc = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
        
        if (userJobDoc.exists) {
          print('Found job in users subcollection');
          jobData = userJobDoc.data();
          
          // Check if the job status is PENDING
          if (jobData != null && jobData.containsKey('status')) {
            isPending = jobData['status'] == 'PENDING';
            print('Job status: ${jobData['status']}, isPending: $isPending');
          } else {
            // Default to PENDING if status field is missing
            isPending = true;
            print('Job status field missing, assuming PENDING by default');
          }
          
          if (!isPending) {
            print('Cannot delete job: Status is not PENDING');
            return false;
          }
        } else {
          print('Job not found in users subcollection');
        }
      } catch (e) {
        print('Error checking job status in users collection: $e');
      }
      
      // If we couldn't find the job in users collection, try jobs collection
      if (jobData == null) {
        try {
          final jobsJobDoc = await _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .get();
              
          if (jobsJobDoc.exists) {
            print('Found job in jobs subcollection');
            jobData = jobsJobDoc.data();
            
            // Check if the job status is PENDING
            if (jobData != null && jobData.containsKey('status')) {
              isPending = jobData['status'] == 'PENDING';
              print('Job status: ${jobData['status']}, isPending: $isPending');
            } else {
              // Default to PENDING if status field is missing
              isPending = true;
              print('Job status field missing, assuming PENDING by default');
            }
            
            if (!isPending) {
              print('Cannot delete job: Status is not PENDING');
              return false;
            }
          } else {
            print('Job not found in jobs subcollection');
          }
        } catch (e) {
          print('Error checking job status in jobs collection: $e');
        }
      }
      
      if (!isPending) {
        print('Cannot delete job: Status is not PENDING');
        return false;
      }
      
      // Now proceed with job deletion if status is PENDING
      bool deleteFromUsers = false;
      
      try {
        if (jobData != null) {
          // Delete from users collection
          await _firestore
              .collection(_usersCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .delete();
              
          deleteFromUsers = true;
          print('Successfully deleted job from users subcollection');
        }
      } catch (e) {
        print('Error deleting job from users collection: $e');
      }
      
      // Also try to delete from jobs/userId/postJobs
      bool deleteFromJobs = false;
      
      try {
        if (jobData != null) {
          // Delete from jobs collection
          await _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .delete();
              
          deleteFromJobs = true;
          print('Successfully deleted job from jobs subcollection');
        }
      } catch (e) {
        print('Error deleting job from jobs collection: $e');
      }
      
      // If we deleted from either collection, record the deletion and return success
      if ((deleteFromUsers || deleteFromJobs) && jobData != null) {
        print('Job deleted from Firestore, now saving to deleted jobs records');
        
        // Make sure the job data has a title for identification
        if (!jobData.containsKey('title') || jobData['title'] == null) {
          jobData['title'] = 'Untitled Job';
        }
        
        // Add job ID to the data if not present
        if (!jobData.containsKey('id')) {
          jobData['id'] = jobId;
        }
        
        // Record the deletion in Firestore - save this result
        bool firestoreDeletedSuccess = false;
        try {
          await _recordDeletedJob(jobId, jobData);
          firestoreDeletedSuccess = true;
          print('Successfully recorded deleted job in Firestore');
        } catch (e) {
          print('Error recording deleted job in Firestore: $e');
        }
        
        // IMPORTANT: Save to SQLite directly here, instead of relying only on addDeletedJob
        String? sqliteUuid;
        try {
          print('Saving deleted job directly to SQLite...');
          // Create a clean copy of job data - ensure it can be serialized
          Map<String, dynamic> cleanJobData = {};
          
          // Copy only basic data fields that can be safely serialized
          jobData.forEach((key, value) {
            // Skip complex objects that might cause serialization issues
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
          cleanJobData['id'] = jobId;
          if (!cleanJobData.containsKey('title') || cleanJobData['title'] == null) {
            cleanJobData['title'] = 'Untitled Job';
          }
          
          // Make sure cleanJobData is JSON serializable
          json.encode(cleanJobData); // This will throw an error if not serializable
          
          // Now it should be safe to save to SQLite
          sqliteUuid = await _databaseHelper.insertDeletedJob(
            userId: currentUserId!,
            jobData: cleanJobData,
          );
          print('SUCCESS: Deleted job saved to SQLite with UUID: $sqliteUuid');
        } catch (e) {
          print('ERROR saving deleted job to SQLite: $e');
          print('Error details: ${e.toString()}');
          
          // Try with an even simpler job object if the first attempt failed
          try {
            print('Trying again with a simplified job object...');
            Map<String, dynamic> simpleJobData = {
              'id': jobId,
              'title': jobData['title'] ?? 'Untitled Job',
              'date': jobData['date'] ?? DateTime.now().toString(),
              'timeType': jobData['timeType'] ?? 'Unknown',
              'location': jobData['location'] ?? 'Unknown',
              'description': jobData['description'] ?? 'No description',
              'deleted_from_firebase': true,
              'deleted_at': DateTime.now().toString(),
            };
            
            sqliteUuid = await _databaseHelper.insertDeletedJob(
              userId: currentUserId!,
              jobData: simpleJobData,
            );
            print('SUCCESS on second attempt: Saved simplified job to SQLite with UUID: $sqliteUuid');
          } catch (e2) {
            print('ERROR: Second attempt also failed: ${e2.toString()}');
          }
        }
        
        // Also remove from post_jobs in SQLite if it exists
        try {
          // Get posted jobs from SQLite
          print('Checking if job exists in SQLite post_jobs table...');
          final sqlitePostedJobs = await _databaseHelper.getPostedJobs(currentUserId!);
          print('Found ${sqlitePostedJobs.length} posted jobs in SQLite');
          
          // Find if this job exists in SQLite
          for (final sqliteJob in sqlitePostedJobs) {
            final Map<String, dynamic> sqliteJobData = sqliteJob['job_data'];
            
            // Check if this is the same job (by docId or any matching field)
            bool isMatchingJob = false;
            if (sqliteJobData.containsKey('docId') && sqliteJobData['docId'] == jobId) {
              isMatchingJob = true;
              print('Found matching job in SQLite by docId');
            } else if (jobData.containsKey('title') && sqliteJobData.containsKey('title') && 
                     jobData['title'] == sqliteJobData['title']) {
              // Match by title and another field for better accuracy
              if ((jobData.containsKey('date') && sqliteJobData.containsKey('date') && 
                   jobData['date'] == sqliteJobData['date']) ||
                  (jobData.containsKey('description') && sqliteJobData.containsKey('description') && 
                   jobData['description'] == sqliteJobData['description'])) {
                isMatchingJob = true;
                print('Found matching job in SQLite by title and other fields');
              }
            }
            
            if (isMatchingJob) {
              print('Deleting job from SQLite post_jobs with UUID: ${sqliteJob['uuid']}');
              int rowsDeleted = await _databaseHelper.deletePostedJob(
                userId: currentUserId!,
                jobUuid: sqliteJob['uuid'],
              );
              print('Deleted $rowsDeleted rows from SQLite post_jobs');
              break;
            }
          }
        } catch (e) {
          print('Error removing job from SQLite post_jobs: $e');
        }
        
        // Notify that job count has changed
        notifyJobCountChanged();
        
        // Return true if at least one deletion was successful or we saved to SQLite
        return deleteFromUsers || deleteFromJobs || sqliteUuid != null;
      } else {
        print('Job was not deleted from Firestore or no job data was found');
      }
      
      return false;
    } catch (e) {
      print('Error deleting job: $e');
      return false;
    }
  }

  // Record a deleted job in Firestore as a subcollection of user
  static Future<void> _recordDeletedJob(String jobId, Map<String, dynamic> jobData) async {
    try {
      if (currentUserId == null) return;
      
      print("Recording deleted job: $jobId with title: ${jobData['title']}");
      
      // Prepare deletion record data
      final deletionData = {
        'originalJobId': jobId,
        'jobTitle': jobData['title'] ?? 'Unknown Job',
        'deletedAt': FieldValue.serverTimestamp(),
        'jobData': jobData, // Keep a copy of the original data
      };
      
      // Remove any migration-related fields from the job data
      if (jobData.containsKey('migratedAt')) jobData.remove('migratedAt');
      if (jobData.containsKey('userJobPath')) jobData.remove('userJobPath');
      if (jobData.containsKey('migrationError')) jobData.remove('migrationError');
      if (jobData.containsKey('migrationErrorAt')) jobData.remove('migrationErrorAt');
      if (jobData.containsKey('permissionError')) jobData.remove('permissionError');
      if (jobData.containsKey('subcollectionSaveError')) jobData.remove('subcollectionSaveError');
      if (jobData.containsKey('errorNote')) jobData.remove('errorNote');
      if (jobData.containsKey('errorTimestamp')) jobData.remove('errorTimestamp');
      
      // 1. Save to users/userId/deletedJobs subcollection
      try {
        await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .add(deletionData);
        
        print("Deleted job recorded in users collection");
      } catch (e) {
        print('Error recording deleted job in users collection: $e');
      }
      
      // 2. Also save to jobs/userId/deletedJobs subcollection for consistency
      try {
        // Ensure the jobs/userId document exists
        await _firestore.collection(_jobsCollection).doc(currentUserId).set({
          'lastUpdated': FieldValue.serverTimestamp()
        }, SetOptions(merge: true));
      
        await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .add(deletionData);
        
        print("Deleted job recorded in jobs collection");
      } catch (e) {
        print('Error recording deleted job in jobs collection: $e');
      }
    } catch (e) {
      print('Error recording deleted job: $e');
    }
  }

  // Add a job to deleted jobs collection
  static Future<bool> addDeletedJob(Map<String, dynamic> job) async {
    try {
      if (currentUserId == null) {
        print('Cannot add deleted job: No current user');
        return false;
      }
      
      print('Adding job to deleted jobs with title: ${job['title'] ?? 'Unknown'}');
      
      // Ensure the job data has a title and id for identification
      if (!job.containsKey('title') || job['title'] == null) {
        job['title'] = 'Untitled Job';
      }
      
      // Generate a temporary ID if not present
      if (!job.containsKey('id') || job['id'] == null) {
        job['id'] = DateTime.now().millisecondsSinceEpoch.toString();
      }
      
      // Create a clean copy of job data to ensure it can be serialized
      Map<String, dynamic> cleanJobData = {};
      
      // Copy only basic data fields that can be safely serialized
      job.forEach((key, value) {
        if (value is String || value is num || value is bool || 
            value is List<String> || value is Map<String, dynamic> || value == null) {
          cleanJobData[key] = value;
        } else if (value is DateTime) {
          cleanJobData[key] = value.toIso8601String();
        } else {
          // For any other types, try to convert to string
          try {
            cleanJobData[key] = value.toString();
          } catch (_) {
            // Skip if toString() fails
          }
        }
      });
      
      // Prepare deletion record data for Firestore
      final deletionData = {
        'jobData': cleanJobData,
        'deletedAt': FieldValue.serverTimestamp(),
      };
      
      // Save to Firestore in users/userId/deletedJobs subcollection
      bool savedToUsers = false;
      
      try {
        DocumentReference ref = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .add(deletionData);
        
        print('Job successfully added to users deletedJobs subcollection with ID: ${ref.id}');
        savedToUsers = true;
      } catch (e) {
        print('Error adding job to users deletedJobs subcollection: $e');
      }
      
      // Also save to jobs/userId/deletedJobs subcollection for consistency
      bool savedToJobs = false;
      
      try {
        // Ensure the jobs/userId document exists
        await _firestore.collection(_jobsCollection).doc(currentUserId).set({
          'lastUpdated': FieldValue.serverTimestamp()
        }, SetOptions(merge: true));
        
        DocumentReference ref = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .add(deletionData);
        
        print('Job successfully added to jobs deletedJobs subcollection with ID: ${ref.id}');
        savedToJobs = true;
      } catch (e) {
        print('Error adding job to jobs deletedJobs subcollection: $e');
      }
      
      // Save to SQLite as well - make sure we're passing JSON-serializable data
      bool savedToSQLite = false;
      String? sqliteUuid;
      try {
        print('Saving job directly to SQLite deleted_jobs table...');
        
        // Make sure cleanJobData is JSON serializable
        try {
          json.encode(cleanJobData); // This will throw an error if not serializable
        } catch (jsonError) {
          print('Warning: Job data not serializable, creating simplified version: $jsonError');
          // Create a simplified version with just the essential fields
          cleanJobData = {
            'id': cleanJobData['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
            'title': cleanJobData['title'] ?? 'Untitled Job',
            'date': cleanJobData['date'] ?? DateTime.now().toString(),
            'timeType': cleanJobData['timeType'] ?? 'Unknown',
            'location': cleanJobData['location'] ?? 'Unknown',
            'description': cleanJobData['description'] ?? 'No description',
          };
        }
        
        sqliteUuid = await _databaseHelper.insertDeletedJob(
          userId: currentUserId!,
          jobData: cleanJobData,
        );
        print('SUCCESS: Job successfully added to SQLite deleted jobs with UUID: $sqliteUuid');
        savedToSQLite = true;
      } catch (e) {
        print('ERROR adding job to SQLite deleted jobs: $e');
        print('Error details: ${e.toString()}');
        
        // Try with an even simpler object
        try {
          print('Trying again with a minimal job object...');
          Map<String, dynamic> minimalJobData = {
            'id': job['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
            'title': job['title'] ?? 'Untitled Job',
            'deleted_at': DateTime.now().toString(),
          };
          
          sqliteUuid = await _databaseHelper.insertDeletedJob(
            userId: currentUserId!,
            jobData: minimalJobData,
          );
          print('SUCCESS on second attempt: Minimal job saved to SQLite with UUID: $sqliteUuid');
          savedToSQLite = true;
        } catch (e2) {
          print('ERROR: Second attempt also failed: ${e2.toString()}');
        }
      }
      
      // No matter what happened, if we saved anywhere, return true
      return savedToUsers || savedToJobs || savedToSQLite;
    } catch (e) {
      print('Error adding job to deleted jobs: $e');
      return false;
    }
  }
  
  // Get deleted jobs for current user
  static Future<List<Map<String, dynamic>>> getDeletedJobs() async {
    try {
      if (currentUserId == null) return [];
      
      List<Map<String, dynamic>> deletedJobs = [];
      
      // 1. Try to get from users/userId/deletedJobs subcollection
      try {
        final usersSnapshot = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .orderBy('deletedAt', descending: true)
            .get();
        
        // Process the results
        for (var doc in usersSnapshot.docs) {
          Map<String, dynamic> data = doc.data();
          // Add the document ID
          data['id'] = doc.id;
          deletedJobs.add(data);
        }
        
        print('Found ${deletedJobs.length} deleted jobs in users collection');
      } catch (e) {
        print('Error getting deleted jobs from users collection: $e');
      }
      
      // If we got results from users collection, return them
      if (deletedJobs.isNotEmpty) {
        return deletedJobs;
      }
      
      // 2. Try to get from jobs/userId/deletedJobs subcollection as fallback
      try {
        final jobsSnapshot = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection('deletedJobs')
            .orderBy('deletedAt', descending: true)
            .get();
        
        // Process the results
        for (var doc in jobsSnapshot.docs) {
          Map<String, dynamic> data = doc.data();
          // Add the document ID
          data['id'] = doc.id;
          deletedJobs.add(data);
        }
        
        print('Found ${deletedJobs.length} deleted jobs in jobs collection');
      } catch (e) {
        print('Error getting deleted jobs from jobs collection: $e');
      }
      
      return deletedJobs;
    } catch (e) {
      print('Error getting deleted jobs: $e');
      return [];
    }
  }
  
  // Get count of deleted jobs for current user
  static Future<int> getDeletedJobsCount([GetOptions? options]) async {
    try {
      if (currentUserId == null) return 0;
      
      int totalCount = 0;
      
      // 1. Try to get count from users/userId/deletedJobs subcollection
      try {
        final usersSnapshot = await _firestore
            .collection(_usersCollection)
          .doc(currentUserId)
            .collection('deletedJobs')
          .get(options); // Use provided options if any
      
        totalCount = usersSnapshot.docs.length;
        print('Found ${totalCount} deleted jobs in users collection');
    } catch (e) {
        print('Error getting deleted jobs count from users collection: $e');
        // Continue to try the jobs collection
      }
      
      // If we got results from users collection and it's not empty, return that count
      if (totalCount > 0) {
        return totalCount;
      }
      
      // 2. Try to get count from jobs/userId/deletedJobs subcollection as fallback
      try {
        final jobsSnapshot = await _firestore
            .collection(_jobsCollection)
              .doc(currentUserId)
            .collection('deletedJobs')
            .get(options); // Use provided options if any
          
        totalCount = jobsSnapshot.docs.length;
        print('Found ${totalCount} deleted jobs in jobs collection');
      } catch (e) {
        print('Error getting deleted jobs count from jobs collection: $e');
        }
      
      return totalCount;
    } catch (e) {
        print('Error getting deleted jobs count: $e');
        return 0;
    }
  }
  
  // Update a job
  static Future<bool> updateJob(String jobId, Job updatedJob) async {
    try {
      if (currentUserId == null) return false;
      
      final jobData = updatedJob.toJson();
      jobData['updatedAt'] = FieldValue.serverTimestamp();
      
      // First try to update in users/userId/postJobs
      bool updatedInUsers = false;
      
      try {
        // Check if job exists in users collection
        DocumentSnapshot userJobDoc = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
        
        if (userJobDoc.exists) {
          // Update in users collection
          await _firestore
              .collection(_usersCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .update(jobData);
              
          updatedInUsers = true;
        }
      } catch (e) {
        print('Error updating job in users collection: $e');
      }
      
      // Also try to update in jobs/userId/postJobs
      bool updatedInJobs = false;
      
      try {
        // Check if job exists in jobs collection
        DocumentSnapshot jobsJobDoc = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
            
        if (jobsJobDoc.exists) {
          // Update in jobs collection
          await _firestore
              .collection(_jobsCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .update(jobData);
              
          updatedInJobs = true;
        }
      } catch (e) {
        print('Error updating job in jobs collection: $e');
      }
      
      // Return success if updated in either collection
      return updatedInUsers || updatedInJobs;
    } catch (e) {
      print('Error updating job: $e');
      return false;
    }
  }
  
  // Save job as favorite
  static Future<bool> saveJobAsFavorite(Map<String, dynamic> job) async {
    try {
      if (currentUserId == null) return false;
      
      // Check if already saved
      bool alreadySaved = await isJobSaved(job);
      if (alreadySaved) return true; // Already saved
      
      // Add metadata
      job['userId'] = currentUserId;
      job['savedAt'] = FieldValue.serverTimestamp();
      
      // Track success for different storage methods
      bool firestoreSuccess = false;
      bool sqliteSuccess = false;
      
      // Save to Firestore
      try {
        await _firestore
            .collection(_savedJobsCollection)
            .doc(currentUserId)
            .collection('jobs')
            .add(job);
        firestoreSuccess = true;
        print('Successfully saved job as favorite to Firestore');
      } catch (e) {
        print('Error saving job as favorite to Firestore: $e');
      }
      
      // Also save to SQLite
      try {
        // Prepare job data for SQLite
        final jobDataForSQLite = Map<String, dynamic>.from(job);
        
        // Convert Firestore timestamp to string
        if (jobDataForSQLite['savedAt'] != null) {
          jobDataForSQLite['savedAt'] = DateTime.now().toIso8601String();
        }
        
        // Save to SQLite using database helper
        String uuid = await _databaseHelper.insertSavedJob(
          userId: currentUserId!,
          jobData: jobDataForSQLite,
        );
        
        sqliteSuccess = true;
        print('Successfully saved job to SQLite with UUID: $uuid');
      } catch (e) {
        print('Error saving job to SQLite: $e');
        print('Error details: ${e.toString()}');
      }
      
      // Return true if either save operation was successful
      return firestoreSuccess || sqliteSuccess;
    } catch (e) {
      print('Error saving job as favorite: $e');
      return false;
    }
  }
  
  // Remove job from favorites
  static Future<bool> removeJobFromFavorites(Map<String, dynamic> job) async {
    try {
      if (currentUserId == null) return false;
      
      // Track success for different storage methods
      bool firestoreSuccess = false;
      bool sqliteSuccess = false;
      
      // Remove from Firestore
      try {
        // Get all saved jobs
        final snapshot = await _firestore
            .collection(_savedJobsCollection)
            .doc(currentUserId)
            .collection('jobs')
            .where('title', isEqualTo: job['title'])
            .where('date', isEqualTo: job['date'])
            .get();
        
        // Delete each matching document
        for (final doc in snapshot.docs) {
          await doc.reference.delete();
        }
        
        firestoreSuccess = true;
        print('Successfully removed job from Firestore favorites');
      } catch (e) {
        print('Error removing job from Firestore favorites: $e');
      }
      
      // Also remove from SQLite
      try {
        // First get all saved jobs from SQLite
        final sqliteSavedJobs = await _databaseHelper.getSavedJobs(currentUserId!);
        
        // Look for matching jobs based on title and date
        bool jobFound = false;
        for (final sqliteJob in sqliteSavedJobs) {
          final jobData = sqliteJob['job_data'] as Map<String, dynamic>;
          
          // Match by title and date
          if (jobData['title'] == job['title'] && jobData['date'] == job['date']) {
            // Delete the job by UUID
            int rowsDeleted = await _databaseHelper.deleteSavedJob(
              userId: currentUserId!,
              jobUuid: sqliteJob['uuid'],
            );
            
            if (rowsDeleted > 0) {
              jobFound = true;
              print('Successfully removed job from SQLite with UUID: ${sqliteJob['uuid']}');
            }
          }
        }
        
        sqliteSuccess = jobFound;
        if (!jobFound) {
          print('No matching job found in SQLite to remove');
        }
      } catch (e) {
        print('Error removing job from SQLite: $e');
        print('Error details: ${e.toString()}');
      }
      
      // Return true if either operation was successful
      return firestoreSuccess || sqliteSuccess;
    } catch (e) {
      print('Error removing job from favorites: $e');
      return false;
    }
  }
  
  // Check if a job is saved
  static Future<bool> isJobSaved(Map<String, dynamic> job) async {
    try {
      if (currentUserId == null) return false;
      
      // Generate a unique job key
      String jobKey = '';
      if (job.containsKey('id') && job['id'] != null) {
        jobKey = job['id'].toString();
      } else {
        // Use title and date as fallback
        final title = job['title'] ?? '';
        final date = job['date'] ?? '';
        jobKey = '$title|$date';
      }
      
      // Flag to track if job is found in either storage
      bool isInFirestore = false;
      bool isInSqlite = false;
      
      // Check Firestore first
      try {
        final snapshot = await _firestore
            .collection(_savedJobsCollection)
            .doc(currentUserId)
            .collection('jobs')
            .where('title', isEqualTo: job['title'])
            .where('date', isEqualTo: job['date'])
            .get();
        
        isInFirestore = snapshot.docs.isNotEmpty;
      } catch (e) {
        print('Error checking saved job in Firestore: $e');
      }
      
      // If already found in Firestore, no need to check SQLite
      if (isInFirestore) return true;
      
      // Check SQLite
      try {
        // Try both methods:
        // 1. Using database helper's isJobSaved method
        isInSqlite = await _databaseHelper.isJobSaved(
          userId: currentUserId!,
          jobId: jobKey,
        );
        
        // 2. If not found, try directly searching all saved jobs
        if (!isInSqlite) {
          final sqliteSavedJobs = await _databaseHelper.getSavedJobs(currentUserId!);
          
          // Check manually through all saved jobs
          for (final sqliteJob in sqliteSavedJobs) {
            final jobData = sqliteJob['job_data'] as Map<String, dynamic>;
            
            // Match by title and date
            if (jobData['title'] == job['title'] && jobData['date'] == job['date']) {
              isInSqlite = true;
              break;
            }
          }
        }
      } catch (e) {
        print('Error checking saved job in SQLite: $e');
      }
      
      // Job is saved if found in either storage
      return isInFirestore || isInSqlite;
    } catch (e) {
      print('Error checking saved job: $e');
      return false;
    }
  }
  
  // Get all saved jobs
  static Future<List<Map<String, dynamic>>> getSavedJobs() async {
    try {
      if (currentUserId == null) return [];
      
      List<Map<String, dynamic>> mergedJobs = [];
      Set<String> uniqueJobKeys = {}; // Track unique jobs to avoid duplicates
      
      // Helper function to generate a unique key for a job
      String generateJobKey(Map<String, dynamic> job) {
        // If job has an ID, use that as it's most reliable
        if (job.containsKey('id') && job['id'] != null) {
          return job['id'].toString();
        }
        
        // Otherwise use a combination of title and date
        final title = job['title'] ?? '';
        final date = job['date'] ?? '';
        return '$title|$date';
      }
      
      // 1. Get saved jobs from Firestore
      try {
        final snapshot = await _firestore
            .collection(_savedJobsCollection)
            .doc(currentUserId)
            .collection('jobs')
            .orderBy('savedAt', descending: true)
            .get();
        
        // Process Firestore jobs
        for (final doc in snapshot.docs) {
          Map<String, dynamic> data = doc.data();
          // Add document ID
          data['savedId'] = doc.id;
          data['source'] = 'firestore';
          
          // Add to merged list if unique
          final jobKey = generateJobKey(data);
          if (!uniqueJobKeys.contains(jobKey)) {
            uniqueJobKeys.add(jobKey);
            mergedJobs.add(data);
          }
        }
        
        print('Retrieved ${snapshot.docs.length} saved jobs from Firestore');
      } catch (e) {
        print('Error getting saved jobs from Firestore: $e');
      }
      
      // 2. Get saved jobs from SQLite
      try {
        // Get saved jobs from SQLite
        final sqliteSavedJobs = await _databaseHelper.getSavedJobs(currentUserId!);
        
        // Process SQLite jobs
        for (final sqliteJob in sqliteSavedJobs) {
          Map<String, dynamic> jobData = sqliteJob['job_data'];
          jobData['sqliteUuid'] = sqliteJob['uuid'];
          jobData['source'] = 'sqlite';
          
          // Add saved timestamp if not present
          if (!jobData.containsKey('savedAt')) {
            jobData['savedAt'] = sqliteJob['saved_at'];
          }
          
          // Add to merged list if unique
          final jobKey = generateJobKey(jobData);
          if (!uniqueJobKeys.contains(jobKey)) {
            uniqueJobKeys.add(jobKey);
            mergedJobs.add(jobData);
          }
        }
        
        print('Retrieved ${sqliteSavedJobs.length} saved jobs from SQLite');
      } catch (e) {
        print('Error getting saved jobs from SQLite: $e');
        print('Error details: ${e.toString()}');
      }
      
      // Sort all jobs by saved timestamp (newest first)
      mergedJobs.sort((a, b) {
        var aDate = a['savedAt'];
        var bDate = b['savedAt'];
        
        // Convert Firestore timestamps to DateTime
        if (aDate != null && aDate.toDate != null) {
          aDate = aDate.toDate();
        } else if (aDate is String) {
          try {
            aDate = DateTime.parse(aDate);
          } catch (_) {
            aDate = DateTime.now(); // Fallback
          }
        }
        
        if (bDate != null && bDate.toDate != null) {
          bDate = bDate.toDate();
        } else if (bDate is String) {
          try {
            bDate = DateTime.parse(bDate);
          } catch (_) {
            bDate = DateTime.now(); // Fallback
          }
        }
        
        // Default to now if parsing fails
        aDate = aDate ?? DateTime.now();
        bDate = bDate ?? DateTime.now();
        
        // Sort descending (newest first)
        return bDate.compareTo(aDate);
      });
      
      print('Returning ${mergedJobs.length} total merged saved jobs');
      return mergedJobs;
    } catch (e) {
      print('Error getting saved jobs: $e');
      return [];
    }
  }

  // Get job by ID - checks both subcollection and legacy collection
  Future<DocumentSnapshot?> getJobById(String jobId) async {
    try {
      if (currentUserId == null) return null;
      
      // Try subcollection first
      DocumentSnapshot subcollectionJob = await _firestore
          .collection(_usersCollection)
          .doc(currentUserId)
          .collection(_postJobsSubcollection)
          .doc(jobId)
          .get();
      
      if (subcollectionJob.exists) {
        return subcollectionJob;
      }
      
      // Fallback to legacy collection
      return await _firestore.collection(_jobsCollection).doc(jobId).get();
    } catch (e) {
      print('Error getting job by ID: $e');
      // Fallback to legacy collection if any error occurs
      try {
        return await _firestore.collection(_jobsCollection).doc(jobId).get();
      } catch (fallbackError) {
        print('Error in fallback getJobById: $fallbackError');
        return null;
      }
    }
  }

  static String getDayOfWeek(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  static String getMonth(int month) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
  
  // Update job image paths with Firebase Storage URLs
  Future<void> updateJobImageUrls(String jobId, List<String> localImagePaths) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');
      
      // Convert all local paths to Firebase Storage URLs
      List<String> firebaseUrls = await _storageService.migrateImagePathsToFirebase(localImagePaths);
      
      // Check if job exists in subcollection
      bool foundInSubcollection = false;
      
      try {
        DocumentSnapshot subcollectionJobDoc = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
        
        foundInSubcollection = subcollectionJobDoc.exists;
        
        if (foundInSubcollection) {
          // Update in subcollection
          await _firestore
              .collection(_usersCollection)
              .doc(currentUserId)
              .collection(_postJobsSubcollection)
              .doc(jobId)
              .update({
                'imagePaths': firebaseUrls,
              });
        }
      } catch (e) {
        print('Error updating image URLs in subcollection: $e');
      }
      
      // Always update in legacy collection for backward compatibility
      await _firestore.collection(_jobsCollection).doc(jobId).update({
        'imagePaths': firebaseUrls,
      });
      
      print('Successfully updated image URLs for job $jobId');
    } catch (e) {
      print('Error updating image URLs: $e');
      throw e;
    }
  }
  
  // Add or update job
  Future<void> saveJobWithFirebaseUrls(String jobId, Map<String, dynamic> jobData) async {
    try {
      if (currentUserId == null) throw Exception('User not logged in');
      
    // If the job has images, ensure they're all Firebase URLs
    if (jobData.containsKey('imagePaths') && jobData['imagePaths'] != null) {
      List<String> imagePaths = List<String>.from(jobData['imagePaths']);
      jobData['imagePaths'] = await _storageService.migrateImagePathsToFirebase(imagePaths);
    }
    
      // Save to subcollection without adding the job ID or path
      await _firestore
          .collection(_usersCollection)
          .doc(currentUserId)
          .collection(_postJobsSubcollection)
          .doc(jobId)
          .set(jobData, SetOptions(merge: true));
      
      // Also save to legacy collection for backward compatibility
      await _firestore
          .collection(_jobsCollection)
          .doc(jobId)
          .set(jobData, SetOptions(merge: true));
    } catch (e) {
      print('Error saving job with Firebase URLs: $e');
      throw e;
    }
  }
  
  // Migrate existing jobs to user subcollections
  static Future<void> migrateJobsToSubcollections() async {
    try {
      if (currentUserId == null) {
        print('No user logged in, cannot migrate jobs');
        return;
      }
      
      print('Starting job migration for user $currentUserId');
      
      // First, ensure the subcollection structure exists by creating a temporary placeholder
      final userDocRef = _firestore.collection(_usersCollection).doc(currentUserId);
      
      try {
        // Check if the subcollection already has documents
        final existingDocs = await userDocRef
            .collection(_postJobsSubcollection)
            .limit(1)
            .get();
        
        if (existingDocs.docs.isEmpty) {
          print('Creating subcollection structure with temporary placeholder');
          
          // Create and immediately delete a temporary placeholder
          final placeholderRef = userDocRef
              .collection(_postJobsSubcollection)
              .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
              
          await placeholderRef.set({
            'isPlaceholder': true,
            'createdAt': FieldValue.serverTimestamp(),
            'temporary': true,
            'note': 'Temporary placeholder to initialize subcollection structure'
          });
          
          // Immediately delete it to keep things clean
          await placeholderRef.delete();
          
          print('Subcollection initialized and placeholder removed');
        }
        
        // Also ensure the deletedJobs subcollection exists
        final existingDeletedDocs = await userDocRef
            .collection('deletedJobs')
            .limit(1)
            .get();
            
        if (existingDeletedDocs.docs.isEmpty) {
          print('Creating deletedJobs subcollection structure');
          
          // Create and immediately delete a temporary placeholder
          final placeholderRef = userDocRef
              .collection('deletedJobs')
              .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
              
          await placeholderRef.set({
            'isPlaceholder': true,
            'createdAt': FieldValue.serverTimestamp(),
            'temporary': true,
            'note': 'Temporary placeholder for deletedJobs subcollection'
          });
          
          // Delete it immediately
          await placeholderRef.delete();
          
          print('deletedJobs subcollection initialized');
        }
      } catch (subError) {
        print('Error creating subcollection structure: $subError');
        print('This is likely a permission error - will skip subcollection operations');
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'Cannot create subcollection due to permission issues: $subError'
        );
      }
      
      // Get all jobs for the current user from legacy collection
      final snapshot = await _firestore
          .collection(_jobsCollection)
          .where('userId', isEqualTo: currentUserId)
          .get();
      
      print('Found ${snapshot.docs.length} jobs to migrate');
      int successCount = 0;
      int skipCount = 0;
      int errorCount = 0;
      
      // For each job, add to user's subcollection
      for (var doc in snapshot.docs) {
        try {
          Map<String, dynamic> jobData = doc.data();
          String legacyJobId = doc.id;
          
          // Skip placeholders and temporary documents
          if (jobData.containsKey('isPlaceholder') && jobData['isPlaceholder'] == true) {
            print('Skipping placeholder document $legacyJobId');
            skipCount++;
            continue;
          }
          
          // Skip documents marked as samples (legacy)
          if (jobData.containsKey('isSample') && jobData['isSample'] == true) {
            print('Skipping sample document $legacyJobId');
            skipCount++;
            continue;
          }
          
          // We can still check userJobPath for migration status, but we'll remove it from the data
          bool alreadyMigrated = jobData.containsKey('userJobPath') && 
              jobData['userJobPath'].startsWith('users/${currentUserId}/postJobs/');
          
          if (alreadyMigrated) {
            print('Job $legacyJobId already migrated, skipping');
            skipCount++;
            continue;
          }
          
          try {
            // Remove any existing ID fields from the data before saving
            if (jobData.containsKey('id')) {
              jobData.remove('id');
            }
            if (jobData.containsKey('docId')) {
              jobData.remove('docId');
            }
            if (jobData.containsKey('userJobPath')) {
              jobData.remove('userJobPath');
            }
            
            // Set subcollection document ID to match legacy ID for consistency
            final subDocRef = userDocRef
                .collection(_postJobsSubcollection)
                .doc(legacyJobId);
            
            // Add only the migration timestamp
            jobData['migratedAt'] = FieldValue.serverTimestamp();
            
            // Save to user's subcollection
            await subDocRef.set(jobData);
            
            // Update legacy document with migration timestamp
            await _firestore
                .collection(_jobsCollection)
                .doc(legacyJobId)
                .update({
                  'migratedAt': FieldValue.serverTimestamp()
                });
            
            print('Migrated job $legacyJobId successfully');
            successCount++;
          } catch (subError) {
            print('Error saving job to subcollection: $subError');
            errorCount++;
          }
        } catch (docError) {
          print('Error processing document: $docError');
          errorCount++;
        }
      }
      
      // Report results
      if (successCount > 0) {
        print('Successfully migrated $successCount jobs to subcollection');
      } else if (skipCount > 0) {
        print('No new jobs to migrate, $skipCount jobs were already migrated or skipped');
      } else if (errorCount > 0) {
        print('Failed to migrate any jobs, encountered $errorCount errors');
      } else {
        print('No jobs found to migrate');
      }
      
      if (errorCount > 0 && successCount == 0) {
        throw FirebaseException(
          plugin: 'cloud_firestore',
          code: 'permission-denied',
          message: 'All migrations failed due to permission issues'
        );
      }
      
      print('Migration completed: $successCount migrated, $skipCount skipped, $errorCount failed');
    } catch (e) {
      print('Error during migration: $e');
      throw e; // Rethrow so the caller can handle it
    }
  }

  // Force subcollection to be visible in Firebase console
  static Future<bool> createVisibleSubcollection() async {
    try {
      if (currentUserId == null) {
        print('No user logged in, cannot create visible subcollection');
        return false;
      }
      
      print('Creating subcollection structure for user: $currentUserId');
      
      bool usersSuccess = false;
      bool jobsSuccess = false;
      
      try {
        // 1. Create structure in users collection
        // First, ensure user document exists
        await _firestore.collection(_usersCollection).doc(currentUserId).set({
          'lastActive': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        // Reference to the user's document
        final userDocRef = _firestore.collection(_usersCollection).doc(currentUserId);
        
        // Create subcollection using temporary placeholder
        final placeholderRef = userDocRef
            .collection(_postJobsSubcollection)
            .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
            
        await placeholderRef.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'willBeDeleted': true,
          'temporary': true,
          'note': 'This temporary document ensures the subcollection exists and will be deleted'
        });
        
        // Delete the placeholder immediately (subcollection will remain)
        await placeholderRef.delete();
        print('Created and removed placeholder to initialize users subcollection');
        usersSuccess = true;
      } catch (userError) {
        print('Error with users subcollection access: $userError');
      }
      
      try {
        // 2. Create structure in jobs collection
        // Ensure jobs/userId document exists
        await _firestore.collection(_jobsCollection).doc(currentUserId).set({
          'lastActive': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        // Reference to the jobs/userId document
        final jobsDocRef = _firestore.collection(_jobsCollection).doc(currentUserId);
        
        // Create subcollection using temporary placeholder
        final jobsPlaceholderRef = jobsDocRef
            .collection(_postJobsSubcollection)
            .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());
            
        await jobsPlaceholderRef.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'willBeDeleted': true,
          'temporary': true,
          'note': 'This temporary document ensures the subcollection exists and will be deleted'
        });
        
        // Delete the placeholder immediately
        await jobsPlaceholderRef.delete();
        print('Created and removed placeholder to initialize jobs subcollection');
        jobsSuccess = true;
      } catch (jobsError) {
        print('Error with jobs subcollection access: $jobsError');
      }
      
      return usersSuccess || jobsSuccess;
    } catch (e) {
      print('Error creating subcollection structure: $e');
      return false;
    }
  }

  // Clean up any placeholder or sample jobs that might have been created by previous versions of the app
  static Future<void> cleanupSampleJobs() async {
    try {
      if (currentUserId == null) return;
      
      print('Looking for sample/placeholder documents to clean up...');
      
      // 1. Check for sample jobs and placeholders in the legacy collection
      try {
        // Find documents that have the isSample flag or are placeholders
        final sampleJobsQuery = await _firestore
            .collection(_jobsCollection)
            .where('isSample', isEqualTo: true)
            .get();
            
        final placeholdersQuery = await _firestore
            .collection(_jobsCollection)
            .where('isPlaceholder', isEqualTo: true)
            .get();
            
        // Also check for documents with sample_job or force_placeholder in the ID
        final sampleIdQuery = await _firestore
            .collection(_jobsCollection)
            .where(FieldPath.documentId, isGreaterThanOrEqualTo: 'sample_job_')
            .where(FieldPath.documentId, isLessThanOrEqualTo: 'sample_job_\uf8ff')
            .get();
            
        final forcePlaceholderQuery = await _firestore
            .collection(_jobsCollection)
            .where(FieldPath.documentId, isGreaterThanOrEqualTo: 'force_placeholder_')
            .where(FieldPath.documentId, isLessThanOrEqualTo: 'force_placeholder_\uf8ff')
            .get();
            
        final tempPlaceholderQuery = await _firestore
            .collection(_jobsCollection)
            .where(FieldPath.documentId, isGreaterThanOrEqualTo: 'temp_placeholder_')
            .where(FieldPath.documentId, isLessThanOrEqualTo: 'temp_placeholder_\uf8ff')
            .get();
        
        // Create a list of all documents to delete
        List<DocumentReference> docsToDelete = [];
        docsToDelete.addAll(sampleJobsQuery.docs.map((doc) => doc.reference));
        docsToDelete.addAll(placeholdersQuery.docs.map((doc) => doc.reference));
        docsToDelete.addAll(sampleIdQuery.docs.map((doc) => doc.reference));
        docsToDelete.addAll(forcePlaceholderQuery.docs.map((doc) => doc.reference));
        docsToDelete.addAll(tempPlaceholderQuery.docs.map((doc) => doc.reference));
        
        // Delete them in batches
        if (docsToDelete.isNotEmpty) {
          print('Found ${docsToDelete.length} sample/placeholder documents to delete in main collection');
          
          // Use batches to delete (maximum 500 operations per batch)
          const int batchSize = 500;
          for (var i = 0; i < docsToDelete.length; i += batchSize) {
            final WriteBatch batch = _firestore.batch();
            
            final end = (i + batchSize < docsToDelete.length) 
                ? i + batchSize 
                : docsToDelete.length;
                
            for (var j = i; j < end; j++) {
              batch.delete(docsToDelete[j]);
            }
            
            await batch.commit();
            print('Deleted batch of ${end - i} documents');
          }
        } else {
          print('No sample/placeholder documents found in main collection');
        }
      } catch (e) {
        print('Error cleaning up documents from main collection: $e');
      }
      
      // 2. Check for sample jobs and placeholders in the user's postJobs subcollection
      try {
        final userDoc = _firestore.collection(_usersCollection).doc(currentUserId);
        
        try {
          // Delete specific sample_job document if it exists (legacy)
          final sampleJobDoc = await userDoc
              .collection(_postJobsSubcollection)
              .doc('sample_job')
              .get();
              
          if (sampleJobDoc.exists) {
            await sampleJobDoc.reference.delete();
            print('Deleted legacy sample_job document from users subcollection');
          }
          
          // Find and delete any documents with isSample = true
          final samplesInSubcollection = await userDoc
              .collection(_postJobsSubcollection)
              .where('isSample', isEqualTo: true)
              .get();
              
          if (samplesInSubcollection.docs.isNotEmpty) {
            print('Found ${samplesInSubcollection.docs.length} sample documents in users subcollection');
            
            // Delete each one
            for (var doc in samplesInSubcollection.docs) {
              await doc.reference.delete();
            }
            
            print('Deleted all sample documents from users subcollection');
          }
          
          // Clean up any placeholder documents
          final placeholders = await userDoc
              .collection(_postJobsSubcollection)
              .where('isPlaceholder', isEqualTo: true)
              .get();
              
          if (placeholders.docs.isNotEmpty) {
            print('Found ${placeholders.docs.length} placeholders in users subcollection');
            
            // Delete each one
            for (var doc in placeholders.docs) {
              await doc.reference.delete();
            }
            
            print('Deleted all placeholder documents from users subcollection');
          }
          
          // Also find any temporary placeholders by ID pattern
          final tempPlaceholders = await userDoc
              .collection(_postJobsSubcollection)
              .where(FieldPath.documentId, isGreaterThanOrEqualTo: 'temp_placeholder_')
              .where(FieldPath.documentId, isLessThanOrEqualTo: 'temp_placeholder_\uf8ff')
              .get();
              
          if (tempPlaceholders.docs.isNotEmpty) {
            print('Found ${tempPlaceholders.docs.length} temporary placeholders in users subcollection');
            for (var doc in tempPlaceholders.docs) {
              await doc.reference.delete();
            }
            print('Deleted all temporary placeholder documents from users subcollection');
          }
        } catch (e) {
          print('Error accessing or cleaning users subcollection: $e');
        }
      } catch (e) {
        print('Error cleaning up documents from users subcollection: $e');
      }
      
      // 3. Check for sample jobs and placeholders in the jobs/userId/postJobs subcollection
      try {
        final jobsDoc = _firestore.collection(_jobsCollection).doc(currentUserId);
        
        try {
          // Delete specific sample_job document if it exists (legacy)
          final sampleJobDoc = await jobsDoc
              .collection(_postJobsSubcollection)
              .doc('sample_job')
              .get();
              
          if (sampleJobDoc.exists) {
            await sampleJobDoc.reference.delete();
            print('Deleted legacy sample_job document from jobs subcollection');
          }
          
          // Find and delete any documents with isSample = true
          final samplesInSubcollection = await jobsDoc
              .collection(_postJobsSubcollection)
              .where('isSample', isEqualTo: true)
              .get();
              
          if (samplesInSubcollection.docs.isNotEmpty) {
            print('Found ${samplesInSubcollection.docs.length} sample documents in jobs subcollection');
            
            // Delete each one
            for (var doc in samplesInSubcollection.docs) {
              await doc.reference.delete();
            }
            
            print('Deleted all sample documents from jobs subcollection');
          }
          
          // Clean up any placeholder documents
          final placeholders = await jobsDoc
              .collection(_postJobsSubcollection)
              .where('isPlaceholder', isEqualTo: true)
              .get();
              
          if (placeholders.docs.isNotEmpty) {
            print('Found ${placeholders.docs.length} placeholders in jobs subcollection');
            
            // Delete each one
            for (var doc in placeholders.docs) {
              await doc.reference.delete();
            }
            
            print('Deleted all placeholder documents from jobs subcollection');
          }
          
          // Also find any temporary placeholders by ID pattern
          final tempPlaceholders = await jobsDoc
              .collection(_postJobsSubcollection)
              .where(FieldPath.documentId, isGreaterThanOrEqualTo: 'temp_placeholder_')
              .where(FieldPath.documentId, isLessThanOrEqualTo: 'temp_placeholder_\uf8ff')
              .get();
              
          if (tempPlaceholders.docs.isNotEmpty) {
            print('Found ${tempPlaceholders.docs.length} temporary placeholders in jobs subcollection');
            for (var doc in tempPlaceholders.docs) {
              await doc.reference.delete();
            }
            print('Deleted all temporary placeholder documents from jobs subcollection');
          }
        } catch (e) {
          print('Error accessing or cleaning jobs subcollection: $e');
        }
      } catch (e) {
        print('Error cleaning up documents from jobs subcollection: $e');
      }
      
      print('Cleanup completed successfully');
    } catch (e) {
      print('Error in cleanupSampleJobs: $e');
    }
  }

  // Helper method to create a Job object from Firestore data
  static Job _createJob(Map<String, dynamic> data, String docId, String userId) {
    try {
      // Make a copy of data so we don't modify the original
      final Map<String, dynamic> dataCopy = Map<String, dynamic>.from(data);
      
      // Set ID and userId locally - these aren't stored in Firestore anymore
      dataCopy['id'] = docId;
      dataCopy['userId'] = userId;
      
      // Set default values for required fields if missing
      dataCopy['title'] = dataCopy['title'] ?? 'Untitled Job';
      dataCopy['date'] = dataCopy['date'] ?? 'No date specified';
      dataCopy['timeType'] = dataCopy['timeType'] ?? 'Part time';
      dataCopy['children'] = dataCopy['children'] ?? 'Not specified';
      dataCopy['location'] = dataCopy['location'] ?? 'No location specified';
      dataCopy['category'] = dataCopy['category'] ?? 'Child Care';
      dataCopy['status'] = dataCopy['status'] ?? 'PENDING'; // Ensure status is set to PENDING by default
      
      // Ensure salary fields are correctly set based on job type
      if (dataCopy['timeType'] == 'Full time' && dataCopy['monthlySalary'] == null) {
        dataCopy['monthlySalary'] = 0; // Default value
      } else if ((dataCopy['timeType'] == 'Part time' || dataCopy['timeType'] == 'One Time') && dataCopy['hourlySalary'] == null) {
        dataCopy['hourlySalary'] = 0; // Default value
      }
      
      return Job.fromJson(dataCopy);
    } catch (e) {
      print('Error creating Job object from data: $e');
      print('Problematic data: $data');
      
      // Create a minimal valid job as fallback
      return Job(
        id: docId,
        userId: userId,
        title: data['title'] ?? 'Error: Invalid Job Data',
        date: data['date'] ?? 'Unknown date',
        timeType: 'Part time',
        children: data['children'] ?? 'Not specified',
        location: data['location'] ?? 'Unknown location',
        category: 'Child Care',
        hourlySalary: 0,
        isPreset: false,
        status: 'PENDING',
      );
    }
  }

  // Check if a job can be deleted (only PENDING status jobs can be deleted)
  static Future<bool> canDeleteJob(String jobId) async {
    try {
      if (currentUserId == null) return false;
      
      print('Checking if job can be deleted: $jobId');
      
      // Try to check status in users/userId/postJobs
      try {
        final userJobDoc = await _firestore
            .collection(_usersCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
        
        if (userJobDoc.exists) {
          final jobData = userJobDoc.data();
          
          // Check if the job status is PENDING
          if (jobData != null && jobData.containsKey('status')) {
            final isPending = jobData['status'] == 'PENDING';
            print('Job status: ${jobData['status']}, isPending: $isPending');
            return isPending;
          } else {
            // Default to PENDING if status field is missing
            print('Job status field missing, assuming PENDING by default');
            return true;
          }
        }
      } catch (e) {
        print('Error checking job status in users collection: $e');
      }
      
      // If we couldn't find the job in users collection, try jobs collection
      try {
        final jobsJobDoc = await _firestore
            .collection(_jobsCollection)
            .doc(currentUserId)
            .collection(_postJobsSubcollection)
            .doc(jobId)
            .get();
            
        if (jobsJobDoc.exists) {
          final jobData = jobsJobDoc.data();
          
          // Check if the job status is PENDING
          if (jobData != null && jobData.containsKey('status')) {
            final isPending = jobData['status'] == 'PENDING';
            print('Job status: ${jobData['status']}, isPending: $isPending');
            return isPending;
          } else {
            // Default to PENDING if status field is missing
            print('Job status field missing, assuming PENDING by default');
            return true;
          }
        }
      } catch (e) {
        print('Error checking job status in jobs collection: $e');
      }
      
      // If we couldn't find the job in either collection, return false
      print('Job not found in any collection');
      return false;
    } catch (e) {
      print('Error checking if job can be deleted: $e');
      return false;
    }
  }
} 
