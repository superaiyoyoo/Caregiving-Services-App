import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_helper.dart';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ProfileImageHistoryService {
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Save a profile image to history
  Future<String?> saveProfileImageToHistory({
    required File imageFile,
    String? imageBase64,
  }) async {
    // Get current user ID
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    
    try {
      // Save a copy of the image to app documents directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String fileName = '${user.uid}_$timestamp${p.extension(imageFile.path)}';
      final String localPath = p.join(appDocDir.path, 'profile_images', fileName);
      
      // Create directory if it doesn't exist
      final Directory imageDir = Directory(p.dirname(localPath));
      if (!await imageDir.exists()) {
        await imageDir.create(recursive: true);
      }
      
      // Copy image file to local storage
      final File savedImage = await imageFile.copy(localPath);
      
      // If imageBase64 is not provided, generate it
      String base64Image = imageBase64 ?? '';
      if (base64Image.isEmpty) {
        List<int> imageBytes = await imageFile.readAsBytes();
        base64Image = base64Encode(imageBytes);
      }
      
      // Save record to database - creates a new entry with timestamp
      final String uuid = await _dbHelper.insertProfileImageHistory(
        userId: user.uid,
        imagePath: savedImage.path,
        imageBase64: base64Image,
      );
      
      print('Created new profile image history record with UUID: $uuid at ${DateTime.now()}');
      return uuid;
    } catch (e) {
      print('Error saving profile image to history: $e');
      return null;
    }
  }
  
  // Save a base64 image to history
  Future<String?> saveBase64ImageToHistory(String base64Image) async {
    // Get current user ID
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    
    try {
      // Convert base64 to file
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      final String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final String fileName = '${user.uid}_$timestamp.jpg';
      final String localPath = p.join(appDocDir.path, 'profile_images', fileName);
      
      // Create directory if it doesn't exist
      final Directory imageDir = Directory(p.dirname(localPath));
      if (!await imageDir.exists()) {
        await imageDir.create(recursive: true);
      }
      
      // Decode and save base64 to file
      List<int> imageBytes = base64Decode(base64Image);
      File file = File(localPath);
      await file.writeAsBytes(imageBytes);
      
      // Save record to database - creates a new record with timestamp
      final String uuid = await _dbHelper.insertProfileImageHistory(
        userId: user.uid,
        imagePath: file.path,
        imageBase64: base64Image,
      );
      
      print('Created new profile image history record with UUID: $uuid');
      return uuid;
    } catch (e) {
      print('Error saving base64 image to history: $e');
      return null;
    }
  }
  
  // Get image history for current user
  Future<List<Map<String, dynamic>>> getProfileImageHistory() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];
    
    try {
      return await _dbHelper.getProfileImageHistory(user.uid);
    } catch (e) {
      print('Error getting profile image history: $e');
      return [];
    }
  }
  
  // Get most recent profile image for current user
  Future<Map<String, dynamic>?> getMostRecentProfileImage() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    
    try {
      return await _dbHelper.getMostRecentProfileImage(user.uid);
    } catch (e) {
      print('Error getting most recent profile image: $e');
      return null;
    }
  }
  
  // Delete all profile image history for current user
  Future<bool> deleteProfileImageHistory() async {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;
    
    try {
      await _dbHelper.deleteProfileImageHistory(user.uid);
      return true;
    } catch (e) {
      print('Error deleting profile image history: $e');
      return false;
    }
  }
} 