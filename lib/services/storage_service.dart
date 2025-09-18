import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final uuid = Uuid();

  // Upload image to Firebase Storage and return download URL
  Future<String> uploadJobImage(File imageFile) async {
    // Create a unique filename using UUID
    String fileName = '${uuid.v4()}${path.extension(imageFile.path)}';
    
    // Reference to storage location
    Reference ref = _storage.ref().child('job_images/$fileName');
    
    // Upload the file
    UploadTask uploadTask = ref.putFile(imageFile);
    TaskSnapshot taskSnapshot = await uploadTask;
    
    // Get download URL
    String downloadUrl = await taskSnapshot.ref.getDownloadURL();
    return downloadUrl;
  }
  
  // Convert local path to Firebase Storage URL if needed
  Future<String> ensureFirebaseUrl(String imagePath) async {
    // If it's already a http/https URL, return it
    if (imagePath.startsWith('http')) {
      return imagePath;
    }
    
    // If it's a local file path, upload it and return the URL
    if (imagePath.startsWith('/data') || imagePath.startsWith('file://')) {
      try {
        File imageFile = File(imagePath);
        if (await imageFile.exists()) {
          return await uploadJobImage(imageFile);
        }
      } catch (e) {
        print('Error converting local path to Firebase URL: $e');
      }
    }
    
    // Return original path if conversion failed
    return imagePath;
  }
  
  // Migrate all image paths in a list to Firebase Storage URLs
  Future<List<String>> migrateImagePathsToFirebase(List<String>? imagePaths) async {
    if (imagePaths == null || imagePaths.isEmpty) {
      return [];
    }
    
    List<String> firebaseUrls = [];
    for (String path in imagePaths) {
      String url = await ensureFirebaseUrl(path);
      firebaseUrls.add(url);
    }
    
    return firebaseUrls;
  }
} 