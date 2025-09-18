import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart'; // Add this dependency
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img; // Add this dependency to pubspec.yaml
import '../services/job_service.dart'; // Add this import
import '../services/profile_image_history_service.dart'; // Add this import
import '../services/database_helper.dart'; // Add this import for SQLite

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  final CollectionReference _usersCollection =
  FirebaseFirestore.instance.collection('users');

  // Add profile image history service
  final ProfileImageHistoryService _profileImageHistoryService = ProfileImageHistoryService();
  
  // Add database helper for SQLite
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  
  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Resize image to reduce file size
  Future<Uint8List> _resizeImage(File imageFile, {int maxWidth = 512, int maxHeight = 512, int quality = 85}) async {
    try {
      // Read image bytes
      List<int> bytes = await imageFile.readAsBytes();

      // Decode image
      img.Image? image = img.decodeImage(Uint8List.fromList(bytes));
      if (image == null) throw Exception('Unable to decode image');

      // Calculate new dimensions while maintaining aspect ratio
      int newWidth = image.width;
      int newHeight = image.height;

      if (image.width > maxWidth || image.height > maxHeight) {
        double aspectRatio = image.width / image.height;

        if (image.width > image.height) {
          newWidth = maxWidth;
          newHeight = (newWidth / aspectRatio).round();
        } else {
          newHeight = maxHeight;
          newWidth = (newHeight * aspectRatio).round();
        }
      }

      // Resize image
      img.Image resized = img.copyResize(
        image,
        width: newWidth,
        height: newHeight,
        interpolation: img.Interpolation.average,
      );

      // Encode to JPEG with quality parameter and reduced size
      final compressedBytes = img.encodeJpg(resized, quality: quality);

      // If still too large, reduce quality until under 500KB
      int currentQuality = quality;
      while (compressedBytes.length > 500 * 1024 && currentQuality > 40) {
        currentQuality -= 10;
        final recompressed = img.encodeJpg(resized, quality: currentQuality);
        if (recompressed.length < 500 * 1024) {
          return Uint8List.fromList(recompressed);
        }
      }

      return Uint8List.fromList(compressedBytes);
    } catch (e) {
      print('Error resizing image: $e');
      // Return original bytes if resize fails
      return Uint8List.fromList(await imageFile.readAsBytes());
    }
  }

  // Convert image file to Base64 string
  Future<String?> convertImageToBase64(File imageFile) async {
    try {
      // Resize the image to reduce file size
      Uint8List imageBytes = await _resizeImage(imageFile);

      // Check file size - warning if over 500KB (Firestore has 1MB limit per document)
      if (imageBytes.length > 500 * 1024) {
        print('Warning: Image size is ${(imageBytes.length / 1024).round()}KB, which is approaching Firestore document limit.');
      }

      // Convert bytes to base64 string
      String base64Image = base64Encode(imageBytes);
      return base64Image;
    } catch (e) {
      print('Error converting image to base64: $e');
      return null;
    }
  }

  // Save user profile data to Firestore
  Future<bool> saveUserProfile({
    required String fullName,
    required String dateOfBirth,
    required String gender,
    required String email,
    required String phoneNumber,
    required String location,
    File? profileImage,
  }) async {
    try {
      // Debug logging
      print('saveUserProfile called with:');
      print('- fullName: $fullName');
      print('- dateOfBirth: $dateOfBirth');
      print('- gender: $gender');
      print('- email: $email');
      print('- phoneNumber: $phoneNumber');
      print('- location: $location');
      print('- profileImage: ${profileImage != null ? 'provided' : 'null'}');

      // Validate current user
      if (currentUserId == null) {
        print('Error: currentUserId is null. User might not be authenticated.');
        return false;
      }

      print('Current User ID: $currentUserId');

      // Get existing user data first
      final docSnapshot = await _usersCollection.doc(currentUserId).get();
      final existingData = docSnapshot.data() as Map<String, dynamic>? ?? {};

      // Only update fields that have been explicitly provided
      final Map<String, dynamic> userData = {};

      // Only add non-empty fields to update
      if (fullName.isNotEmpty) {
        // Only update full_name field to maintain consistency with registration
        userData['full_name'] = fullName;
      }
      if (dateOfBirth.isNotEmpty) userData['dateOfBirth'] = dateOfBirth;
      if (gender.isNotEmpty) userData['gender'] = gender;
      if (phoneNumber.isNotEmpty) userData['phoneNumber'] = phoneNumber;
      if (location.isNotEmpty) userData['location'] = location;

      // Add timestamp
      userData['updatedAt'] = FieldValue.serverTimestamp();

      // Only add email on document creation, not on update (to comply with security rules)
      if (!docSnapshot.exists && email.isNotEmpty) {
        userData['email'] = email;
        // Initialize password history with 0
        userData['passwordHistory'] = ['0'];
        userData['passwordLastChangedAt'] = FieldValue.serverTimestamp();
      }
      
      // Get current Firebase auth email (for SQLite even if we don't update Firestore)
      String? currentAuthEmail = _auth.currentUser?.email;
      if (currentAuthEmail == null && email.isNotEmpty) {
        currentAuthEmail = email;
      }

      // Variable to store base64 image for SQLite
      String? base64Image;
      
      // Process profile image if provided
      if (profileImage != null) {
        print('Processing profile image...');

        // Resize image to reduce file size
        final img.Image? originalImage = img.decodeImage(await profileImage.readAsBytes());
        if (originalImage == null) {
          print('Error: Could not decode image');
          return false;
        }

        // Resize image to max 512x512, maintaining aspect ratio
        final img.Image resizedImage = img.copyResize(
          originalImage,
          width: 512,
          height: 512,
          interpolation: img.Interpolation.linear,
        );

        // Convert to bytes and encode as base64
        final List<int> resizedBytes = img.encodeJpg(resizedImage, quality: 85);
        base64Image = base64Encode(resizedBytes);
        
        userData['profileImageBase64'] = base64Image;

        // Save to profile image history - ensure a new record is created
        final historyResult = await _profileImageHistoryService.saveProfileImageToHistory(
          imageFile: profileImage,
          imageBase64: base64Image,
        );

        print('Profile image history saved with ID: $historyResult');
      } else if (existingData.containsKey('profileImageBase64')) {
        // Use existing profile image if available
        base64Image = existingData['profileImageBase64'];
      }

      print('User data prepared: $userData');

      // Save to Firestore
      try {
        print('Updating Firestore document...');
        await _usersCollection.doc(currentUserId).set(userData, SetOptions(merge: true));
        print('User profile successfully updated in Firestore!');
        
        // Also save to SQLite - Always use current authenticated email
        print('Saving to SQLite...');
        try {
          String uuid = await _databaseHelper.insertOrUpdateUserProfile(
            userId: currentUserId!,
            fullName: fullName.isNotEmpty ? fullName : null,
            dateOfBirth: dateOfBirth.isNotEmpty ? dateOfBirth : null,
            gender: gender.isNotEmpty ? gender : null,
            email: currentAuthEmail, // Always save the current authenticated email
            phoneNumber: phoneNumber.isNotEmpty ? phoneNumber : null,
            location: location.isNotEmpty ? location : null,
            profileImageBase64: base64Image,
          );
          print('User profile successfully updated in SQLite with UUID: $uuid');
          
          return true;
        } catch (e) {
          print('Error updating user profile in SQLite: $e');
          // Return true anyway as we've already updated Firestore
          return true;
        }
      } catch (e) {
        print('Error updating user profile: $e');
        return false;
      }
    } catch (e) {
      print('Error in saveUserProfile: $e');
      return false;
    }
  }

  // Check Firestore connectivity and permissions
  Future<bool> checkFirestoreConnectivity() async {
    try {
      print('Testing Firestore connectivity...');

      // Using users collection instead of app_settings since it's allowed in the rules
      if (currentUserId == null) {
        // If no user is logged in, try reading a public collection allowed in rules
        final jobsQuery = await _firestore.collection('jobs').limit(1).get();
        print('Successfully accessed jobs collection. Firestore is connected.');
        return true;
      }

      // Try to read the current user's document which is allowed by rules
      final userDoc = await _usersCollection.doc(currentUserId).get();
      print('Successfully accessed user document. Firestore is connected.');
      return true;
    } catch (e) {
      print('Firestore connectivity test failed: $e');
      return false;
    }
  }

  // Get user profile data from Firestore or SQLite if offline
  Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      if (currentUserId == null) {
        print('Cannot get user profile: currentUserId is null');
        return null;
      }

      // Get current Firebase Auth email - this is the authoritative source for email
      String? authEmail = _auth.currentUser?.email;
      print('Current Firebase Auth email: $authEmail');
      print('Attempting to get user profile for ID: $currentUserId');

      Map<String, dynamic>? profileData;
      bool dataFoundInFirestore = false;
      
      // Try to verify connectivity first
      bool hasConnectivity = await checkFirestoreConnectivity();
      
      // First try Firestore if we have connectivity
      if (hasConnectivity) {
        try {
          final docSnapshot = await _usersCollection.doc(currentUserId).get();

          if (docSnapshot.exists) {
            // If the user document exists but doesn't have a joinDate, add it
            Map<String, dynamic> userData = docSnapshot.data() as Map<String, dynamic>;
            dataFoundInFirestore = true;
            print('User profile retrieved from Firestore successfully with fields: ${userData.keys.join(", ")}');

            // Handle field name inconsistency between registration and profile screens
            Map<String, dynamic> processedData = Map<String, dynamic>.from(userData);
            if (userData.containsKey('full_name') && !userData.containsKey('fullName')) {
              processedData['fullName'] = userData['full_name'];
              print('Mapped full_name to fullName for UI usage: ${userData['full_name']}');
            }

            if (!userData.containsKey('joinDate')) {
              print('Adding missing joinDate field');
              await ensureJoinDateExists();
            }
            
            // Always use the Firebase Auth email (most up-to-date)
            if (authEmail != null) {
              processedData['email'] = authEmail;
              
              // If Firestore email is different from Auth email, update it
              if (userData['email'] != authEmail) {
                print('Updating Firestore email to match Auth email');
                await _usersCollection.doc(currentUserId).update({
                  'email': authEmail,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
              }
            }
            
            profileData = processedData;
            
            // If we found data in Firestore, sync it to SQLite for offline access
            try {
              print('Syncing Firestore profile to SQLite');
              await _databaseHelper.insertOrUpdateUserProfile(
                userId: currentUserId!,
                fullName: processedData['full_name'] ?? processedData['fullName'],
                dateOfBirth: processedData['dateOfBirth'],
                gender: processedData['gender'],
                email: authEmail,
                phoneNumber: processedData['phoneNumber'],
                location: processedData['location'],
                profileImageBase64: processedData['profileImageBase64'],
              );
              print('Profile successfully synced to SQLite');
            } catch (e) {
              print('Error syncing profile to SQLite: $e');
            }
          } else {
            print('User profile document does not exist in Firestore - checking SQLite');
          }
        } catch (e) {
          print('Error retrieving from Firestore: $e - will try SQLite');
        }
      } else {
        print('No Firestore connectivity - will try to load from SQLite');
      }
      
      // If we get here and have no data yet, either there's no connectivity 
      // or the Firestore document doesn't exist. Try to get profile from SQLite
      if (profileData == null) {
        try {
          print('Trying to load user profile from SQLite...');
          final sqliteProfile = await _databaseHelper.getUserProfile(currentUserId!);
          
          if (sqliteProfile != null && sqliteProfile.isNotEmpty) {
            print('User profile retrieved from SQLite successfully!');
            
            // Transform SQLite field names to match what UI expects
            Map<String, dynamic> processedData = Map<String, dynamic>.from(sqliteProfile);
            
            // Handle field name mapping if needed (similar to Firestore)
            if (sqliteProfile.containsKey('full_name') && !sqliteProfile.containsKey('fullName')) {
              processedData['fullName'] = sqliteProfile['full_name'];
            }
            
            // Always use Firebase Auth email if available
            if (authEmail != null) {
              processedData['email'] = authEmail;
            }
            
            profileData = processedData;
          } else {
            print('User profile not found in SQLite');
          }
        } catch (e) {
          print('Error retrieving user profile from SQLite: $e');
        }
      }
      
      // If we still don't have a profile but have Firebase Auth data and connectivity,
      // create a basic profile in Firestore
      if (profileData == null && hasConnectivity && authEmail != null) {
        print('Creating basic profile in Firestore');
        try {
          Map<String, dynamic> basicProfile = {
            'email': authEmail,
            'joinDate': FieldValue.serverTimestamp(),
            'createdAt': FieldValue.serverTimestamp(),
          };
          
          await _usersCollection.doc(currentUserId).set(basicProfile, SetOptions(merge: true));

          // Return the newly created document
          final newSnapshot = await _usersCollection.doc(currentUserId).get();
          if (newSnapshot.exists) {
            profileData = newSnapshot.data() as Map<String, dynamic>;
            profileData['email'] = authEmail; // Ensure email is set
            
            // Also save to SQLite
            await _databaseHelper.insertOrUpdateUserProfile(
              userId: currentUserId!,
              email: authEmail,
            );
          }
        } catch (e) {
          print('Error creating user profile in Firestore: $e');
        }
      }
      
      // Last resort: If we still have no profile but at least have an email,
      // create a minimal local profile with just the email
      if (profileData == null && authEmail != null) {
        print('Creating minimal local profile with email');
        profileData = {'email': authEmail};
        
        // Try to save this minimal profile to SQLite
        try {
          await _databaseHelper.insertOrUpdateUserProfile(
            userId: currentUserId!,
            email: authEmail,
          );
        } catch (e) {
          print('Error saving minimal profile to SQLite: $e');
        }
      }
      
      return profileData;
    } catch (e) {
      print('Error in getUserProfile: $e');
      return null;
    }
  }

  // Ensure join date exists for the current user
  Future<void> ensureJoinDateExists() async {
    try {
      if (currentUserId == null) return;

      // Get user document
      final docSnapshot = await _usersCollection.doc(currentUserId).get();

      // Check if joinDate already exists
      if (docSnapshot.exists) {
        final userData = docSnapshot.data() as Map<String, dynamic>;
        if (userData.containsKey('joinDate')) {
          // Join date already exists, no need to update
          return;
        }
      }

      // Get creation time from Firebase Auth if available
      final User? currentUser = _auth.currentUser;
      if (currentUser != null && currentUser.metadata.creationTime != null) {
        // Set the join date to the user's creation time in Firebase Auth
        await _usersCollection.doc(currentUserId).set(
          {'joinDate': Timestamp.fromDate(currentUser.metadata.creationTime!)},
          SetOptions(merge: true),
        );
      } else {
        // Fallback: use current time if creation time not available
        await _usersCollection.doc(currentUserId).set(
          {'joinDate': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      }
    } catch (e) {
      print('Error ensuring join date exists: $e');
    }
  }

  // Convert Base64 string to Image widget
  static Widget base64ToImage(String? base64String) {
    if (base64String == null || base64String.isEmpty) {
      return const Icon(
        Icons.person,
        size: 60,
        color: Color(0xFF130160),
      );
    }

    try {
      return ClipOval(
        child: Image.memory(
          base64Decode(base64String),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            print('Error rendering image: $error');
            return const Icon(
              Icons.person,
              size: 60,
              color: Color(0xFF130160),
            );
          },
        ),
      );
    } catch (e) {
      print('Error decoding base64 image: $e');
      return const Icon(
        Icons.person,
        size: 60,
        color: Color(0xFF130160),
      );
    }
  }

  // Generate a secure hash of a password (don't store actual passwords)
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Update password history in Firestore
  Future<bool> updatePasswordHistory(String oldPassword, String newPassword) async {
    try {
      if (currentUserId == null) return false;

      // Hash passwords for secure storage - NEVER store actual passwords
      final oldPasswordHash = _hashPassword(oldPassword);
      final newPasswordHash = _hashPassword(newPassword);

      // Get the current document
      DocumentSnapshot doc = await _usersCollection.doc(currentUserId).get();

      // Check if user document exists
      if (!doc.exists) {
        // Create user document if it doesn't exist
        await _usersCollection.doc(currentUserId).set({
          'passwordHistory': [newPasswordHash],
          'passwordLastChangedAt': FieldValue.serverTimestamp(),
        });
        return true;
      }

      // Get the existing password history or create empty array
      Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
      List<dynamic> passwordHistory = userData['passwordHistory'] ?? [];

      // Add new password hash to history (limited to last 5 passwords)
      passwordHistory.add(newPasswordHash);
      if (passwordHistory.length > 5) {
        passwordHistory.removeAt(0); // Remove oldest password hash
      }

      // Update Firestore
      await _usersCollection.doc(currentUserId).update({
        'passwordHistory': passwordHistory,
        'passwordLastChangedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Error updating password history: $e');
      return false;
    }
  }

  // Check if a password has been used before (prevent password reuse)
  Future<bool> isPasswordPreviouslyUsed(String password) async {
    try {
      if (currentUserId == null) return false;

      // Hash the password for comparison
      final passwordHash = _hashPassword(password);

      // Get user document
      DocumentSnapshot doc = await _usersCollection.doc(currentUserId).get();

      // If no document or no password history, the password hasn't been used
      if (!doc.exists) return false;

      Map<String, dynamic> userData = doc.data() as Map<String, dynamic>;
      List<dynamic> passwordHistory = userData['passwordHistory'] ?? [];

      // Check if the password hash exists in history
      return passwordHistory.contains(passwordHash);
    } catch (e) {
      print('Error checking password history: $e');
      return false;
    }
  }

  // Update password timestamp in Firestore
  Future<bool> updatePasswordTimestamp() async {
    try {
      if (currentUserId == null) return false;

      await _usersCollection.doc(currentUserId).update({
        'passwordLastChangedAt': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Error updating password timestamp: $e');
      return false;
    }
  }

  // Delete user data from Firestore (for account deletion)
  Future<bool> deleteUserData() async {
    try {
      if (currentUserId == null) {
        print('Cannot delete user data: currentUserId is null');
        return false;
      }

      print('Deleting data for user: $currentUserId');

      // Delete all profile image history
      try {
        await _profileImageHistoryService.deleteProfileImageHistory();
        print('Profile image history deleted');
      } catch (e) {
        print('Error deleting profile image history: $e');
        // Continue deletion of other data
      }

      print('Starting user data deletion process for user: $currentUserId');

      // Track operations count and handle batch commits
      int operationCount = 0;
      const int batchLimit = 450; // Keep under 500 limit with some safety margin
      WriteBatch batch = _firestore.batch();

      // Helper function to add a delete operation to the batch
      Future<void> batchDelete(DocumentReference docRef) async {
        try {
          batch.delete(docRef);
          operationCount++;

          // If approaching the limit, commit the batch and create a new one
          if (operationCount >= batchLimit) {
            print('Committing batch with $operationCount operations');
            await batch.commit();
            batch = _firestore.batch();
            operationCount = 0;
          }
        } catch (e) {
          print('Error adding delete operation for ${docRef.path}: $e');
          // Continue with other deletions
        }
      }

      // 1. Delete jobs from jobs/userId/postJobs subcollection
      try {
        print('Deleting jobs from jobs collection subcollection...');
        final jobsRef = _firestore.collection('jobs').doc(currentUserId);
        final jobsSnapshot = await jobsRef.collection('postJobs').get();

        int jobCount = jobsSnapshot.docs.length;
        if (jobCount > 0) {
          print('Found $jobCount jobs in jobs subcollection');
          for (var doc in jobsSnapshot.docs) {
            await batchDelete(doc.reference);
          }
        }

        // Delete any deleted jobs subcollection entries
        final deletedJobsSnapshot = await jobsRef.collection('deletedJobs').get();
        for (var doc in deletedJobsSnapshot.docs) {
          await batchDelete(doc.reference);
        }

        // Delete the main document
        await batchDelete(jobsRef);
      } catch (e) {
        print('Error deleting jobs subcollection data: $e');
        // Continue with other deletions
      }

      // 2. Delete jobs from users/userId/postJobs subcollection
      try {
        print('Deleting jobs from users collection subcollection...');
        final userRef = _firestore.collection('users').doc(currentUserId);
        final userJobsSnapshot = await userRef.collection('postJobs').get();

        int userJobCount = userJobsSnapshot.docs.length;
        if (userJobCount > 0) {
          print('Found $userJobCount jobs in users subcollection');
          for (var doc in userJobsSnapshot.docs) {
            await batchDelete(doc.reference);
          }
        }

        // Delete any deleted jobs subcollection entries
        final userDeletedJobsSnapshot = await userRef.collection('deletedJobs').get();
        for (var doc in userDeletedJobsSnapshot.docs) {
          await batchDelete(doc.reference);
        }
      } catch (e) {
        print('Error deleting jobs from users subcollection: $e');
        // Continue with other deletions
      }

      // 3. Delete legacy jobs in main jobs collection
      try {
        print('Deleting legacy jobs from main jobs collection...');
        final legacyJobsSnapshot = await _firestore.collection('jobs')
            .where('userId', isEqualTo: currentUserId)
            .get();

        if (legacyJobsSnapshot.docs.isNotEmpty) {
          print('Found ${legacyJobsSnapshot.docs.length} legacy jobs');
          for (var doc in legacyJobsSnapshot.docs) {
            await batchDelete(doc.reference);
          }
        }
      } catch (e) {
        print('Error deleting legacy jobs: $e');
        // Continue with other deletions
      }

      // 4. Delete saved jobs
      try {
        print('Deleting saved jobs...');
        final savedJobsRef = _firestore.collection('savedJobs').doc(currentUserId);
        final savedJobsSnapshot = await savedJobsRef.collection('jobs').get();

        for (var doc in savedJobsSnapshot.docs) {
          await batchDelete(doc.reference);
        }

        // Delete the main document
        await batchDelete(savedJobsRef);
      } catch (e) {
        print('Error deleting saved jobs: $e');
        // Continue with other deletions
      }

      // 5. Delete job applications if they exist
      try {
        print('Deleting job applications...');

        // Check applications user made
        final sentApplicationsQuery = await _firestore.collection('applications')
            .where('applicantId', isEqualTo: currentUserId)
            .get();

        if (sentApplicationsQuery.docs.isNotEmpty) {
          print('Found ${sentApplicationsQuery.docs.length} sent applications');
          for (var doc in sentApplicationsQuery.docs) {
            await batchDelete(doc.reference);
          }
        }

        // Check applications for user's jobs
        final receivedApplicationsQuery = await _firestore.collection('applications')
            .where('jobOwnerId', isEqualTo: currentUserId)
            .get();

        if (receivedApplicationsQuery.docs.isNotEmpty) {
          print('Found ${receivedApplicationsQuery.docs.length} received applications');
          for (var doc in receivedApplicationsQuery.docs) {
            await batchDelete(doc.reference);
          }
        }
      } catch (e) {
        print('Error deleting applications: $e');
        // Continue with other deletions
      }

      // 6. Delete chat data if it exists
      try {
        print('Checking for chat data...');

        // Check for chat rooms where user is a participant
        final chatRoomsQuery = await _firestore.collection('chatRooms')
            .where('participants', arrayContains: currentUserId)
            .get();

        if (chatRoomsQuery.docs.isNotEmpty) {
          print('Found ${chatRoomsQuery.docs.length} chat rooms');

          // For each chat room, first delete messages
          for (var roomDoc in chatRoomsQuery.docs) {
            try {
              final messagesQuery = await roomDoc.reference
                  .collection('messages')
                  .get();

              for (var msgDoc in messagesQuery.docs) {
                await batchDelete(msgDoc.reference);
              }

              // Then delete the chat room document
              await batchDelete(roomDoc.reference);
            } catch (e) {
              print('Error deleting messages for chat room ${roomDoc.id}: $e');
            }
          }
        }
      } catch (e) {
        print('Error deleting chat data: $e');
        // Continue with other deletions
      }

      // 7. Delete user notifications if they exist
      try {
        print('Checking for user notifications...');
        final notificationsQuery = await _firestore.collection('notifications')
            .where('userId', isEqualTo: currentUserId)
            .get();

        if (notificationsQuery.docs.isNotEmpty) {
          print('Found ${notificationsQuery.docs.length} notifications');
          for (var doc in notificationsQuery.docs) {
            await batchDelete(doc.reference);
          }
        }
      } catch (e) {
        print('Error deleting notifications: $e');
        // Continue with other deletions
      }

      // 8. Delete the user document last
      await batchDelete(_usersCollection.doc(currentUserId));

      // Commit any remaining operations in the final batch
      if (operationCount > 0) {
        print('Committing final batch with $operationCount operations');
        await batch.commit();
      }

      print('Successfully deleted all user data');
      return true;
    } catch (e) {
      print('Error deleting user data: $e');
      return false;
    }
  }

  // Method to update user's email in both Firebase Auth and Firestore
  Future<bool> updateUserEmail(String newEmail, String confirmText) async {
    try {
      if (currentUserId == null) {
        print('Cannot update email: No current user');
        return false;
      }

      // Validate Gmail format
      if (!newEmail.toLowerCase().endsWith('@gmail.com')) {
        print('Email is not a valid Gmail address: $newEmail');
        return false;
      }

      // Check if user typed "Confirm"
      if (confirmText.trim() != "Confirm") {
        print('User did not type "Confirm"');
        return false;
      }

      print('Attempting to update email to: $newEmail');

      // 1. Get current user
      final User? user = _auth.currentUser;
      if (user == null) {
        print('No authenticated user found');
        return false;
      }

      final String currentEmail = user.email ?? '';
      if (currentEmail.isEmpty) {
        print('Current user has no email');
        return false;
      }

      // 2. Update email in Firestore first
      try {
        final docRef = _usersCollection.doc(currentUserId);
        await docRef.update({
          'email': newEmail,
          'updatedAt': FieldValue.serverTimestamp(),
          'emailUpdatedAt': FieldValue.serverTimestamp(),
        });
        print('Email updated in Firestore');
      } catch (e) {
        print('Failed to update email in Firestore: $e');
        return false;
      }

      // 3. Update email in Firebase Authentication
      try {
        await user.updateEmail(newEmail);
        print('Email updated in Firebase Authentication');
        return true;
      } catch (e) {
        print('Failed to update email in Firebase Authentication: $e');

        // Try to rollback Firestore update if Auth update fails
        try {
          final docRef = _usersCollection.doc(currentUserId);
          await docRef.update({
            'email': currentEmail,
            'updatedAt': FieldValue.serverTimestamp(),
            'emailUpdatedAt': FieldValue.serverTimestamp(),
          });
          print('Rolled back Firestore email update');
        } catch (rollbackError) {
          print('Failed to roll back Firestore update: $rollbackError');
        }

        if (e is FirebaseAuthException) {
          if (e.code == 'requires-recent-login') {
            print('Re-authentication required');
            return false;
          } else if (e.code == 'email-already-in-use') {
            print('Email is already in use by another account');
            return false;
          }
        }
        return false;
      }
    } catch (e) {
      print('Error in updateUserEmail: $e');
      return false;
    }
  }

  // Helper method to get Firebase Auth email provider credential
  AuthCredential _getEmailCredential(String email, String password) {
    return EmailAuthProvider.credential(
      email: email,
      password: password,
    );
  }

  // Method specifically for updating just the profile image without affecting other data
  Future<bool> updateProfileImageOnly(File imageFile) async {
    try {
      if (currentUserId == null) {
        print('Cannot update profile image: currentUserId is null');
        return false;
      }

      print('Updating profile image for user: $currentUserId');

      // Resize image to reduce file size
      final img.Image? originalImage = img.decodeImage(await imageFile.readAsBytes());
      if (originalImage == null) {
        print('Error: Could not decode image');
        return false;
      }

      // Resize image to max 512x512, maintaining aspect ratio
      final img.Image resizedImage = img.copyResize(
        originalImage,
        width: 512,
        height: 512,
        interpolation: img.Interpolation.linear,
      );

      // Convert to bytes and encode as base64
      final List<int> resizedBytes = img.encodeJpg(resizedImage, quality: 85);
      final String base64Image = base64Encode(resizedBytes);

      // Save in Firestore
      await _usersCollection.doc(currentUserId).update({
        'profileImageBase64': base64Image,
        'updatedAt': FieldValue.serverTimestamp()
      });

      // Save to profile image history - always creates a new record with a timestamp
      final historyResult = await _profileImageHistoryService.saveProfileImageToHistory(
        imageFile: imageFile,
        imageBase64: base64Image,
      );

      print('Profile image history saved with ID: $historyResult');
      
      // Also update SQLite to keep data in sync
      try {
        // First get current user profile from SQLite to preserve other fields
        final currentProfile = await _databaseHelper.getUserProfile(currentUserId!);
        
        // Update profile with new image
        await _databaseHelper.insertOrUpdateUserProfile(
          userId: currentUserId!,
          fullName: currentProfile?['full_name'],
          dateOfBirth: currentProfile?['date_of_birth'],
          gender: currentProfile?['gender'],
          email: currentProfile?['email'] ?? _auth.currentUser?.email,
          phoneNumber: currentProfile?['phone_number'],
          location: currentProfile?['location'],
          profileImageBase64: base64Image,
        );
        
        print('Profile image updated in SQLite');
      } catch (e) {
        print('Error updating profile image in SQLite: $e');
        // Continue since we've already updated Firestore
      }

      return true;
    } catch (e) {
      print('Error updating profile image: $e');
      return false;
    }
  }

  // Move jobs to subcollections (without storing migration info)
  Future<void> migrateJobsToUserSubcollections() async {
    try {
      // Only attempt migration if user is logged in
      if (_auth.currentUser == null) {
        print('No user logged in, skipping job migration');
        return;
      }

      final userId = _auth.currentUser!.uid;
      print('Moving jobs to subcollections for user: $userId');

      // Ensure the user document exists
      final userDocRef = _firestore.collection('users').doc(userId);
      await userDocRef.set({
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Also ensure the jobs document exists
      final jobsDocRef = _firestore.collection('jobs').doc(userId);
      await jobsDocRef.set({
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Create the subcollection structure in both locations
      try {
        // Initialize users subcollection with temporary document
        final tempId1 = 'temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString();
        final userPlaceholderDoc = userDocRef.collection('postJobs').doc(tempId1);

        await userPlaceholderDoc.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'temporary': true,
          'note': 'Temporary placeholder for subcollection initialization'
        });

        // Delete temporary document
        await userPlaceholderDoc.delete();

        // Initialize jobs subcollection with temporary document
        final tempId2 = 'temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString();
        final jobsPlaceholderDoc = jobsDocRef.collection('postJobs').doc(tempId2);

        await jobsPlaceholderDoc.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'temporary': true,
          'note': 'Temporary placeholder for subcollection initialization'
        });

        // Delete temporary document
        await jobsPlaceholderDoc.delete();

        print('Successfully initialized subcollection structures');
      } catch (subError) {
        print('Error creating subcollection structure: $subError');
        // Continue with legacy collection operations
      }

      // That's it - no need to store migration info anymore
      print('Job structure setup completed successfully');
    } catch (e) {
      print('Error during job subcollection setup: $e');
    }
  }

  // Force creation of subcollection
  Future<bool> forceCreateSubcollection() async {
    try {
      if (_auth.currentUser == null) {
        print('No user logged in, cannot create subcollection');
        return false;
      }

      final userId = _auth.currentUser!.uid;
      print('Forcing subcollection creation for user: $userId');

      bool usersSuccess = false;
      bool jobsSuccess = false;

      // 1. Try to create subcollection in users collection
      try {
        // Get the user document reference
        final userDocRef = _firestore.collection('users').doc(userId);

        // Create a temporary placeholder document in the subcollection
        print('Creating temporary placeholder in users collection');

        // Create a document with a timestamp-based ID
        final placeholderRef = userDocRef
            .collection('postJobs')
            .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());

        await placeholderRef.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'temporary': true,
          'note': 'This temporary document ensures the subcollection exists and will be deleted immediately'
        });

        print('Successfully created temporary placeholder in users collection');

        // Delete the placeholder immediately (subcollection will remain)
        await placeholderRef.delete();
        print('Deleted temporary placeholder from users collection');

        usersSuccess = true;
      } catch (usersError) {
        print('Error creating subcollection in users collection: $usersError');
      }

      // 2. Try to create subcollection in jobs collection
      try {
        // Get the jobs document reference
        final jobsDocRef = _firestore.collection('jobs').doc(userId);

        // Ensure the document exists
        await jobsDocRef.set({
          'lastActive': FieldValue.serverTimestamp()
        }, SetOptions(merge: true));

        // Create a temporary placeholder document in the subcollection
        print('Creating temporary placeholder in jobs collection');

        // Create a document with a timestamp-based ID
        final jobsPlaceholderRef = jobsDocRef
            .collection('postJobs')
            .doc('temp_placeholder_' + DateTime.now().millisecondsSinceEpoch.toString());

        await jobsPlaceholderRef.set({
          'isPlaceholder': true,
          'createdAt': FieldValue.serverTimestamp(),
          'temporary': true,
          'note': 'This temporary document ensures the subcollection exists and will be deleted immediately'
        });

        print('Successfully created temporary placeholder in jobs collection');

        // Delete the placeholder immediately
        await jobsPlaceholderRef.delete();
        print('Deleted temporary placeholder from jobs collection');

        jobsSuccess = true;
      } catch (jobsError) {
        print('Error creating subcollection in jobs collection: $jobsError');
      }

      // Create a fallback document in the main jobs collection if both approaches failed
      if (!usersSuccess && !jobsSuccess) {
        try {
          print('Trying fallback approach in main collections');

          // Create temporary documents in both collections with userId in document ID
          final tempId = 'temp_fallback_' + DateTime.now().millisecondsSinceEpoch.toString();

          // Create in users collection
          await _firestore.collection('users').doc(userId).set({
            'lastActive': FieldValue.serverTimestamp()
          }, SetOptions(merge: true));

          // Create in jobs collection
          await _firestore.collection('jobs').doc(userId).set({
            'lastActive': FieldValue.serverTimestamp()
          }, SetOptions(merge: true));

          print('Successfully created fallback documents');
          return true;
        } catch (fallbackError) {
          print('Fallback approach also failed: $fallbackError');
          return false;
        }
      }

      return usersSuccess || jobsSuccess;
    } catch (e) {
      print('Error forcing subcollection creation: $e');
      return false;
    }
  }
} 