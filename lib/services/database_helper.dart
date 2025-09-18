import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';
import 'dart:convert';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  final Uuid _uuid = Uuid();
  
  // Singleton pattern
  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    try {
      String path = join(await getDatabasesPath(), 'hughub_mobile.db');
      print('Initializing database at path: $path');
      
      return await openDatabase(
        path,
        version: 3, // Increment version number to trigger onUpgrade
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          // Verify tables exist on database open
          await _verifyTablesExist(db);
          print('Database opened successfully');
        },
      );
    } catch (e) {
      print('Error initializing database: $e');
      rethrow;
    }
  }
  
  // Verify all required tables exist, create any missing tables
  Future<void> _verifyTablesExist(Database db) async {
    try {
      // Get list of all tables in the database
      final tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table'");
      final tableNames = tables.map((t) => t['name'] as String).toList();
      
      print('Existing tables: $tableNames');
      
      // Check if each required table exists, create if missing
      if (!tableNames.contains('profile_image_history')) {
        print('Creating missing table: profile_image_history');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS profile_image_history (
            uuid TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            image_path TEXT NOT NULL,
            image_base64 TEXT,
            updated_at TEXT NOT NULL
          )
        ''');
      }
      
      if (!tableNames.contains('user_profiles')) {
        print('Creating missing table: user_profiles');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS user_profiles (
            uuid TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            full_name TEXT,
            date_of_birth TEXT,
            gender TEXT,
            email TEXT,
            phone_number TEXT,
            location TEXT,
            profile_image_base64 TEXT,
            updated_at TEXT NOT NULL
          )
        ''');
      }
      
      if (!tableNames.contains('saved_jobs')) {
        print('Creating missing table: saved_jobs');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS saved_jobs (
            uuid TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            job_data TEXT NOT NULL,
            saved_at TEXT NOT NULL
          )
        ''');
      }
      
      if (!tableNames.contains('deleted_jobs')) {
        print('Creating missing table: deleted_jobs');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS deleted_jobs (
            uuid TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            job_data TEXT NOT NULL,
            deleted_at TEXT NOT NULL
          )
        ''');
      }
      
      if (!tableNames.contains('post_jobs')) {
        print('Creating missing table: post_jobs');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS post_jobs (
            uuid TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            job_data TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      }
    } catch (e) {
      print('Error verifying tables: $e');
    }
  }
  
  // Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    print('Upgrading database from version $oldVersion to $newVersion');
    
    if (oldVersion < 2) {
      print('Performing upgrade to version 2...');
      // Drop and recreate tables for version 2
      await db.execute('DROP TABLE IF EXISTS profile_image_history');
      await db.execute('DROP TABLE IF EXISTS user_profiles');
      await db.execute('DROP TABLE IF EXISTS saved_jobs');
      await db.execute('DROP TABLE IF EXISTS deleted_jobs');
      await db.execute('DROP TABLE IF EXISTS post_jobs');
      
      // Create tables with new schema
      await _onCreate(db, 2);
    }
    
    if (oldVersion < 3) {
      print('Performing upgrade to version 3...');
      // For version 3, we'll just verify all tables exist correctly
      await _verifyTablesExist(db);
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create profile image history table with UUID as primary identifier
    await db.execute('''
      CREATE TABLE profile_image_history (
        uuid TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        image_path TEXT NOT NULL,
        image_base64 TEXT,
        updated_at TEXT NOT NULL
      )
    ''');
    
    // Create user profiles table with UUID as primary identifier
    await db.execute('''
      CREATE TABLE user_profiles (
        uuid TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        full_name TEXT,
        date_of_birth TEXT,
        gender TEXT,
        email TEXT,
        phone_number TEXT,
        location TEXT,
        profile_image_base64 TEXT,
        updated_at TEXT NOT NULL
      )
    ''');
    
    // Create saved jobs table with UUID as primary identifier
    await db.execute('''
      CREATE TABLE saved_jobs (
        uuid TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        job_data TEXT NOT NULL,
        saved_at TEXT NOT NULL
      )
    ''');
    
    // Create deleted jobs table with UUID as primary identifier
    await db.execute('''
      CREATE TABLE deleted_jobs (
        uuid TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        job_data TEXT NOT NULL,
        deleted_at TEXT NOT NULL
      )
    ''');
    
    // Create post jobs table with UUID as primary identifier
    await db.execute('''
      CREATE TABLE post_jobs (
        uuid TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        job_data TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }
  
  // Helper method to ensure two digits for date/time components
  String _twoDigits(int n) {
    return n.toString().padLeft(2, '0');
  }
  
  // Get current formatted date time
  String _getCurrentFormattedDateTime() {
    final now = DateTime.now();
    return "${now.year}-${_twoDigits(now.month)}-${_twoDigits(now.day)} "
           "${_twoDigits(now.hour)}:${_twoDigits(now.minute)}:${_twoDigits(now.second)}";
  }
  
  // Generate a sequential UUID starting from 1
  Future<String> _generateUuid(String tableName) async {
    try {
      final db = await database;
      
      // First check if the table exists
      final tableCheck = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?", 
        [tableName]
      );
      
      if (tableCheck.isEmpty) {
        print('Warning: Table $tableName does not exist. Creating a new UUID.');
        return '1'; // Return 1 as the first ID
      }
      
      // Use a safer query that works even when the table is empty
      final result = await db.rawQuery('''
        SELECT CASE 
          WHEN EXISTS (SELECT 1 FROM $tableName) 
          THEN COALESCE(MAX(CAST(uuid AS INTEGER)), 0) 
          ELSE 0 
        END as max_uuid FROM $tableName
      ''');
      
      int maxUuid = 0;
      if (result.isNotEmpty && result.first['max_uuid'] != null) {
        try {
          var maxUuidValue = result.first['max_uuid'];
          if (maxUuidValue is int) {
            maxUuid = maxUuidValue;
          } else {
            maxUuid = int.tryParse(maxUuidValue.toString()) ?? 0;
          }
        } catch (e) {
          print('Error parsing UUID from $tableName: $e');
          // In case of any parsing error, default to 0
        }
      }
      
      return (maxUuid + 1).toString();
    } catch (e) {
      print('Error generating UUID for $tableName: $e');
      // Fallback to random UUID if SQL fails
      return DateTime.now().millisecondsSinceEpoch.toString();
    }
  }

  // Insert a new profile image history record
  Future<String> insertProfileImageHistory({
    required String userId,
    required String imagePath,
    String? imageBase64,
  }) async {
    final db = await database;
    
    // Generate UUID
    final String uuid = await _generateUuid('profile_image_history');
    
    // Insert with UUID as primary key
    await db.insert(
      'profile_image_history',
      {
        'uuid': uuid,
        'user_id': userId,
        'image_path': imagePath,
        'image_base64': imageBase64,
        'updated_at': _getCurrentFormattedDateTime(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    
    return uuid; // Return the generated UUID
  }

  // Get profile image history for a specific user
  Future<List<Map<String, dynamic>>> getProfileImageHistory(String userId) async {
    final db = await database;

    return await db.query(
      'profile_image_history',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
  }

  // Get most recent profile image for a user
  Future<Map<String, dynamic>?> getMostRecentProfileImage(String userId) async {
    final db = await database;

    final List<Map<String, dynamic>> result = await db.query(
      'profile_image_history',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
      limit: 1,
    );

    if (result.isNotEmpty) {
      return result.first;
    }

    return null;
  }

  // Delete profile image history for a user (for GDPR compliance)
  Future<int> deleteProfileImageHistory(String userId) async {
    final db = await database;

    return await db.delete(
      'profile_image_history',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
  
  // Insert or update user profile
  Future<String> insertOrUpdateUserProfile({
    required String userId,
    String? fullName,
    String? dateOfBirth,
    String? gender,
    String? email,
    String? phoneNumber,
    String? location,
    String? profileImageBase64,
  }) async {
    try {
      final db = await database;
      
      // Check if profile exists
      final List<Map<String, dynamic>> existingProfiles = await db.query(
        'user_profiles',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      
      final formattedDateTime = _getCurrentFormattedDateTime();
      Map<String, dynamic> userData = {
        'user_id': userId,
        'updated_at': formattedDateTime,
      };
      
      // Add non-null fields
      if (fullName != null) userData['full_name'] = fullName;
      if (dateOfBirth != null) userData['date_of_birth'] = dateOfBirth;
      if (gender != null) userData['gender'] = gender;
      if (email != null) userData['email'] = email;
      if (phoneNumber != null) userData['phone_number'] = phoneNumber;
      if (location != null) userData['location'] = location;
      if (profileImageBase64 != null) userData['profile_image_base64'] = profileImageBase64;

      String uuid;
      
      if (existingProfiles.isEmpty) {
        // Insert new profile
        uuid = await _generateUuid('user_profiles');
        userData['uuid'] = uuid;
        await db.insert('user_profiles', userData);
      } else {
        try {
          // Update existing profile
          uuid = existingProfiles.first['uuid'] as String;
          await db.update(
            'user_profiles',
            userData,
            where: 'uuid = ?',
            whereArgs: [uuid],
          );
        } catch (e) {
          // Handle case where uuid might be missing or invalid
          print('Error updating user profile: $e');
          uuid = await _generateUuid('user_profiles');
          userData['uuid'] = uuid;
          await db.insert('user_profiles', userData);
        }
      }
      
      return uuid;
    } catch (e) {
      print('Error in insertOrUpdateUserProfile: $e');
      throw e; // Re-throw to allow handling at a higher level
    }
  }
  
  // Get user profile
  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final db = await database;
      
      final List<Map<String, dynamic>> result = await db.query(
        'user_profiles',
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      
      if (result.isNotEmpty) {
        return result.first;
      }
      
      return null;
    } catch (e) {
      print('Error retrieving user profile: $e');
      return null;
    }
  }
  
  // Insert saved job
  Future<String> insertSavedJob({
    required String userId,
    required Map<String, dynamic> jobData,
  }) async {
    final db = await database;
    
    // Convert job data to JSON string
    final String jobDataJson = json.encode(jobData);
    
    // Generate UUID
    final String uuid = await _generateUuid('saved_jobs');
    
    final Map<String, dynamic> data = {
      'uuid': uuid,
      'user_id': userId,
      'job_data': jobDataJson,
      'saved_at': _getCurrentFormattedDateTime(),
    };
    
    await db.insert('saved_jobs', data);
    
    return uuid;
  }
  
  // Get saved jobs for a user
  Future<List<Map<String, dynamic>>> getSavedJobs(String userId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> result = await db.query(
      'saved_jobs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'saved_at DESC',
    );
    
    // Parse job_data JSON in each result
    return result.map((job) {
      final Map<String, dynamic> parsedJob = Map<String, dynamic>.from(job);
      parsedJob['job_data'] = json.decode(job['job_data']);
      return parsedJob;
    }).toList();
  }
  
  // Delete saved job
  Future<int> deleteSavedJob({
    required String userId,
    required String jobUuid,
  }) async {
    final db = await database;
    
    return await db.delete(
      'saved_jobs',
      where: 'user_id = ? AND uuid = ?',
      whereArgs: [userId, jobUuid],
    );
  }
  
  // Check if job is saved
  Future<bool> isJobSaved({
    required String userId,
    required String jobId, // This could be any unique identifier in the job data
  }) async {
    final db = await database;
    
    // Get all saved jobs for user
    final List<Map<String, dynamic>> savedJobs = await getSavedJobs(userId);
    
    // Check if any job has matching ID
    return savedJobs.any((job) {
      final jobData = job['job_data'];
      return jobData['id'] == jobId || 
             jobData['jobId'] == jobId || 
             jobData['job_id'] == jobId;
    });
  }
  
  // Insert deleted job
  Future<String> insertDeletedJob({
    required String userId,
    required Map<String, dynamic> jobData,
  }) async {
    final db = await database;
    
    // Convert job data to JSON string
    final String jobDataJson = json.encode(jobData);
    
    // Generate UUID
    final String uuid = await _generateUuid('deleted_jobs');
    
    final Map<String, dynamic> data = {
      'uuid': uuid,
      'user_id': userId,
      'job_data': jobDataJson,
      'deleted_at': _getCurrentFormattedDateTime(),
    };
    
    await db.insert('deleted_jobs', data);
    
    return uuid;
  }
  
  // Get deleted jobs for a user
  Future<List<Map<String, dynamic>>> getDeletedJobs(String userId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> result = await db.query(
      'deleted_jobs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'deleted_at DESC',
    );
    
    // Parse job_data JSON in each result
    return result.map((job) {
      final Map<String, dynamic> parsedJob = Map<String, dynamic>.from(job);
      parsedJob['job_data'] = json.decode(job['job_data']);
      return parsedJob;
    }).toList();
  }
  
  // Insert posted job
  Future<String> insertPostedJob({
    required String userId,
    required Map<String, dynamic> jobData,
  }) async {
    final db = await database;
    
    // Convert job data to JSON string
    final String jobDataJson = json.encode(jobData);
    
    // Generate UUID
    final String uuid = await _generateUuid('post_jobs');
    
    final String currentDateTime = _getCurrentFormattedDateTime();
    
    final Map<String, dynamic> data = {
      'uuid': uuid,
      'user_id': userId,
      'job_data': jobDataJson,
      'created_at': currentDateTime,
      'updated_at': currentDateTime,
    };
    
    await db.insert('post_jobs', data);
    
    return uuid;
  }
  
  // Update posted job
  Future<int> updatePostedJob({
    required String userId,
    required String jobUuid,
    required Map<String, dynamic> jobData,
  }) async {
    final db = await database;
    
    // Convert job data to JSON string
    final String jobDataJson = json.encode(jobData);
    
    return await db.update(
      'post_jobs',
      {
        'job_data': jobDataJson,
        'updated_at': _getCurrentFormattedDateTime(),
      },
      where: 'user_id = ? AND uuid = ?',
      whereArgs: [userId, jobUuid],
    );
  }
  
  // Get posted jobs for a user
  Future<List<Map<String, dynamic>>> getPostedJobs(String userId) async {
    final db = await database;
    
    final List<Map<String, dynamic>> result = await db.query(
      'post_jobs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    
    // Parse job_data JSON in each result
    return result.map((job) {
      final Map<String, dynamic> parsedJob = Map<String, dynamic>.from(job);
      parsedJob['job_data'] = json.decode(job['job_data']);
      return parsedJob;
    }).toList();
  }
  
  // Delete posted job
  Future<int> deletePostedJob({
    required String userId,
    required String jobUuid,
  }) async {
    final db = await database;
    
    return await db.delete(
      'post_jobs',
      where: 'user_id = ? AND uuid = ?',
      whereArgs: [userId, jobUuid],
    );
  }
}