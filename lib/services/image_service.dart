import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

class ImageService {
  // 1MB in bytes
  static const int MAX_IMAGE_SIZE = 1024 * 1024; // 1MB
  
  // Check if image exceeds size limit
  static Future<bool> isImageTooLarge(File imageFile) async {
    try {
      final int fileSize = await imageFile.length();
      return fileSize > MAX_IMAGE_SIZE;
    } catch (e) {
      print('Error checking image size: $e');
      return false; // Assume it's not too large if we can't check
    }
  }
  
  // Check if a list of images has any that exceed the size limit
  static Future<bool> hasOversizedImages(List<File> images) async {
    for (File image in images) {
      if (await isImageTooLarge(image)) {
        return true;
      }
    }
    return false;
  }
  
  // Convert a File to base64 string
  static Future<String> fileToBase64(File imageFile) async {
    try {
      // Check file size first
      if (await isImageTooLarge(imageFile)) {
        throw Exception('Image exceeds 1MB size limit');
      }
      
      List<int> imageBytes = await imageFile.readAsBytes();
      String base64String = base64Encode(imageBytes);
      return base64String;
    } catch (e) {
      print('Error converting image to base64: $e');
      throw e;
    }
  }
  
  // Convert a list of File images to base64 strings
  static Future<List<String>> filesToBase64List(List<File> images) async {
    // Check for oversized images first
    if (await hasOversizedImages(images)) {
      throw Exception('One or more images exceed 1MB size limit');
    }
    
    List<String> base64Images = [];
    for (File imageFile in images) {
      try {
        String base64String = await fileToBase64(imageFile);
        base64Images.add(base64String);
      } catch (e) {
        print('Error converting image to base64: $e');
        // Continue with other images if one fails
      }
    }
    return base64Images;
  }
  
  // Convert web image (Uint8List) to base64 string
  static String webImageToBase64(Uint8List bytes) {
    // Check size for web images too
    if (bytes.length > MAX_IMAGE_SIZE) {
      throw Exception('Image exceeds 1MB size limit');
    }
    
    String base64String = base64Encode(bytes);
    return base64String;
  }
  
  // Convert a list of web images to base64 strings
  static List<String> webImagesToBase64List(List<Uint8List> images) {
    // Check all web images first
    for (Uint8List image in images) {
      if (image.length > MAX_IMAGE_SIZE) {
        throw Exception('One or more images exceed 1MB size limit');
      }
    }
    
    List<String> base64Images = [];
    for (Uint8List bytes in images) {
      try {
        String base64String = webImageToBase64(bytes);
        base64Images.add(base64String);
      } catch (e) {
        print('Error converting web image to base64: $e');
        // Continue with other images if one fails
      }
    }
    return base64Images;
  }
  
  // Check if a string is a base64 image
  static bool isBase64Image(String str) {
    // Common base64 image patterns:
    // - JPEG images typically start with "/9j/"
    // - PNG images typically start with "iVBOR"
    // - SVG images may start with "PHN2"
    if (str.startsWith('/9j/') || 
        str.startsWith('iVBOR') || 
        str.startsWith('PHN2') ||
        str.startsWith('data:image')) {
      return true;
    }
    
    // Try to decode it to see if it's valid base64
    try {
      base64Decode(str);
      return true;
    } catch (e) {
      return false;
    }
  }
  
  // Get image format for MemoryImage widget
  static Uint8List base64ToBytes(String base64String) {
    try {
      // Remove data:image/jpeg;base64, prefix if exists
      if (base64String.contains(',')) {
        base64String = base64String.split(',')[1];
      }
      
      return base64Decode(base64String);
    } catch (e) {
      print('Error decoding base64 string: $e');
      // Return an empty byte array to avoid crashes
      return Uint8List(0);
    }
  }
  
  // Compress and convert a File to base64 string with quality control
  static Future<String> compressAndConvertToBase64(File imageFile, {int quality = 85, int maxWidth = 800, int maxHeight = 800}) async {
    try {
      // Check file size first
      if (await isImageTooLarge(imageFile)) {
        throw Exception('Image exceeds 1MB size limit');
      }
      
      // Read the file
      List<int> bytes = await imageFile.readAsBytes();
      
      // Decode the image
      img.Image? image = img.decodeImage(Uint8List.fromList(bytes));
      if (image == null) {
        print('Failed to decode image');
        return await fileToBase64(imageFile); // Fallback to original method
      }
      
      // Resize the image if needed
      if (image.width > maxWidth || image.height > maxHeight) {
        double aspectRatio = image.width / image.height;
        int targetWidth = maxWidth;
        int targetHeight = maxHeight;
        
        if (aspectRatio > 1) {
          // Width is greater than height
          targetHeight = (targetWidth / aspectRatio).round();
        } else {
          // Height is greater than width
          targetWidth = (targetHeight * aspectRatio).round();
        }
        
        // Resize with good quality 
        image = img.copyResize(
          image,
          width: targetWidth,
          height: targetHeight,
          interpolation: img.Interpolation.linear,
        );
      }
      
      // Encode as JPEG with specified quality
      List<int> compressedBytes = img.encodeJpg(image, quality: quality);
      
      // Check compressed size
      if (compressedBytes.length > MAX_IMAGE_SIZE) {
        throw Exception('Image exceeds 1MB size limit even after compression');
      }
      
      // Convert to base64
      String base64String = base64Encode(compressedBytes);
      print('Compressed image size: ${compressedBytes.length} bytes, Base64 length: ${base64String.length}');
      
      return base64String;
    } catch (e) {
      print('Error compressing image: $e');
      if (e.toString().contains('1MB size limit')) {
        throw e; // Re-throw size limit errors
      }
      // Fallback to regular conversion
      return await fileToBase64(imageFile);
    }
  }
  
  // Compress and convert a list of files with quality control
  static Future<List<String>> compressAndConvertList(List<File> images, {int quality = 85}) async {
    // Check for oversized images first
    if (await hasOversizedImages(images)) {
      throw Exception('One or more images exceed 1MB size limit');
    }
    
    List<String> base64Images = [];
    for (File imageFile in images) {
      try {
        String base64String = await compressAndConvertToBase64(imageFile, quality: quality);
        base64Images.add(base64String);
      } catch (e) {
        print('Error compressing image: $e');
        if (e.toString().contains('1MB size limit')) {
          throw e; // Re-throw size limit errors
        }
        // Try regular conversion as fallback
        try {
          String base64String = await fileToBase64(imageFile);
          base64Images.add(base64String);
        } catch (e) {
          print('Fallback conversion also failed: $e');
        }
      }
    }
    return base64Images;
  }
} 