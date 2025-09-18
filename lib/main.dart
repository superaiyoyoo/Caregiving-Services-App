import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'services/user_service.dart';
import 'services/job_service.dart';
import 'services/database_helper.dart';

void main() async {
//TODO - Insert initialisation of Firebase
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize background services
  await _initializeBackgroundServices();
  
  runApp(const MyApp());
}

// Initialize background services like migrations
Future<void> _initializeBackgroundServices() async {
  try {
    // Initialize SQLite database
    print('Initializing SQLite database...');
    final databaseHelper = DatabaseHelper();
    await databaseHelper.database; // This will create the database and tables if they don't exist or upgrade them
    print('SQLite database initialized successfully');
    
    // Initialize UserService for potential migrations
    final userService = UserService();
    
    // First, ensure the subcollection structure exists
    JobService.createVisibleSubcollection().then((result) {
      print('Visible subcollection created: $result');
    }).catchError((error) {
      print('Error creating visible subcollection: $error');
    });
    
    // Then try to run the job migration in the background
    userService.migrateJobsToUserSubcollections().then((_) {
      print('Initial job migration check completed');
    }).catchError((error) {
      print('Error in initial job migration: $error');
    });
    
    // Optionally, if Firebase has issues, try to sync data between SQLite and Firestore
    _syncDataIfNeeded(userService).then((_) {
      print('Data synchronization check completed');
    }).catchError((error) {
      print('Error in data synchronization: $error');
    });
  } catch (e) {
    print('Error initializing background services: $e');
  }
}

// Synchronize data between SQLite and Firestore if needed
Future<void> _syncDataIfNeeded(UserService userService) async {
  try {
    // Check if we can connect to Firestore
    bool hasFirestoreConnection = await userService.checkFirestoreConnectivity();
    if (!hasFirestoreConnection) {
      print('Warning: Unable to connect to Firestore. App will use local SQLite data only.');
      return;
    }
    
    // We don't need to do anything here - each service already handles 
    // loading from both Firestore and SQLite and merging the results
    print('Firestore connection available - services will merge data from both sources');
  } catch (e) {
    print('Error checking Firestore connectivity: $e');
  }
}