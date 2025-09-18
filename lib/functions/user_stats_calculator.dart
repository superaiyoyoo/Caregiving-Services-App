import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/job_service.dart';

class UserStatsCalculator {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Flag to indicate if stats need to be refreshed
  static bool _statsNeedRefresh = false;
  
  // Track if the stats dialog is currently open
  static bool isDialogOpen = false;

  // Get the current user ID
  static String? get currentUserId => _auth.currentUser?.uid;
  
  // Mark stats for refresh (call this after job deletion)
  static void markStatsForRefresh() {
    _statsNeedRefresh = true;
  }

  // Debug method to check deleted jobs collection
  static Future<void> debugDeletedJobs() async {
    if (currentUserId == null) {
      print("DEBUG: No current user ID found");
      return;
    }
    
    try {
      print("DEBUG: Checking deleted jobs for user: $currentUserId");
      
      // Get the deleted jobs collection from the new structure
      // Try from users collection first
      try {
        final userSnapshot = await _firestore
            .collection('users')
            .doc(currentUserId)
            .collection('deletedJobs')
            .get(GetOptions(source: Source.server));
        
        print("DEBUG: Found ${userSnapshot.docs.length} deleted jobs in users collection");
        
        // Print each deleted job
        for (var doc in userSnapshot.docs) {
          print("DEBUG: Deleted job ID: ${doc.id}");
          print("DEBUG: Deleted job data: ${doc.data()}");
        }
      } catch (e) {
        print("DEBUG ERROR: Error checking deleted jobs in users collection: $e");
      }
      
      // Also check in the jobs collection
      try {
        final jobsSnapshot = await _firestore
            .collection('jobs')
            .doc(currentUserId)
            .collection('deletedJobs')
            .get(GetOptions(source: Source.server));
        
        print("DEBUG: Found ${jobsSnapshot.docs.length} deleted jobs in jobs collection");
        
        // Print each deleted job
        for (var doc in jobsSnapshot.docs) {
          print("DEBUG: Deleted job ID: ${doc.id}");
          print("DEBUG: Deleted job data: ${doc.data()}");
        }
      } catch (e) {
        print("DEBUG ERROR: Error checking deleted jobs in jobs collection: $e");
      }
    } catch (e) {
      print("DEBUG ERROR: Error checking deleted jobs: $e");
    }
  }

  // Calculate all user statistics
  static Future<Map<String, dynamic>> calculateUserStats({bool forceRefresh = false}) async {
    Map<String, dynamic> stats = {};
    
    try {
      if (currentUserId == null) {
        return {'error': 'Not logged in'};
      }
      
      // Initialize counters
      int totalJobs = 0;
      int childCareJobs = 0;
      int petCareJobs = 0;
      int housekeepingJobs = 0;
      
      // Get options for cache control
      final options = forceRefresh ? GetOptions(source: Source.server) : null;
      
      // First, try to get jobs from users/userId/postJobs subcollection
      try {
        final usersSnapshot = await _firestore
            .collection('users')
            .doc(currentUserId)
            .collection('postJobs')
            .get(options);
        
        // Add to total count
        totalJobs += usersSnapshot.docs.length;
        
        // Count jobs by category
        for (var doc in usersSnapshot.docs) {
          final data = doc.data();
          if (data.containsKey('category')) {
            final category = data['category'].toString().toLowerCase();
            
            if (category.contains('child') || category.contains('baby')) {
              childCareJobs++;
            } else if (category.contains('pet') || category.contains('animal')) {
              petCareJobs++;
            } else if (category.contains('house') || category.contains('cleaning') || 
                      category.contains('maid') || category.contains('helper')) {
              housekeepingJobs++;
            }
          }
        }
        
        print("Found ${usersSnapshot.docs.length} jobs in users collection");
      } catch (e) {
        print('Error getting jobs from users collection: $e');
        // Continue to try the jobs collection
      }
      
      // If we didn't find any jobs in the users collection, or want to be thorough,
      // also check jobs/userId/postJobs subcollection
      if (totalJobs == 0) {
        try {
          final jobsSnapshot = await _firestore
              .collection('jobs')
              .doc(currentUserId)
              .collection('postJobs')
              .get(options);
          
          // Process if we haven't found any jobs yet, or if we're being thorough
          if (totalJobs == 0) {
            // Reset counters if we're starting fresh
            totalJobs = jobsSnapshot.docs.length;
            childCareJobs = 0;
            petCareJobs = 0;
            housekeepingJobs = 0;
            
            // Count jobs by category
            for (var doc in jobsSnapshot.docs) {
              final data = doc.data();
              if (data.containsKey('category')) {
                final category = data['category'].toString().toLowerCase();
                
                if (category.contains('child') || category.contains('baby')) {
                  childCareJobs++;
                } else if (category.contains('pet') || category.contains('animal')) {
                  petCareJobs++;
                } else if (category.contains('house') || category.contains('cleaning') || 
                          category.contains('maid') || category.contains('helper')) {
                  housekeepingJobs++;
                }
              }
            }
          }
          
          print("Found ${jobsSnapshot.docs.length} jobs in jobs collection");
        } catch (e) {
          print('Error getting jobs from jobs collection: $e');
        }
      }
      
      // Store category counts
      stats['total_jobs'] = totalJobs;
      stats['child_care_jobs'] = childCareJobs;
      stats['pet_care_jobs'] = petCareJobs;
      stats['housekeeping_jobs'] = housekeepingJobs;
      
      // Get current user's UID for display
      stats['current_user'] = currentUserId;
      
      print("USER STATS: Jobs by ${currentUserId}: Total: ${stats['total_jobs']}, Child Care: $childCareJobs, Pet Care: $petCareJobs, Housekeeping: $housekeepingJobs");
      
      // Reset refresh flag after calculations
      _statsNeedRefresh = false;
      
      return stats;
    } catch (e) {
      print('Error calculating user stats: $e');
      return {'error': e.toString()};
    }
  }
  
  // Show a dialog with user statistics
  static Future<void> showUserStatsDialog(BuildContext context) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF130160)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Loading Your Statistics...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF130160),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      
      // Calculate the stats with cache bust if needed
      isDialogOpen = true;
      final stats = await calculateUserStats(forceRefresh: true);
      
      // Close loading dialog
      Navigator.pop(context);
      
      // Show stats dialog
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            width: double.maxFinite,
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Header with close button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'My Job Statistics',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF130160),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () {
                        isDialogOpen = false;
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
                
                const Divider(),
                
                // Stats items
                const SizedBox(height: 10),
                _buildStatItem('Total Jobs', stats['total_jobs'] ?? 0),
                _buildStatItem('Child Care Jobs', stats['child_care_jobs'] ?? 0),
                _buildStatItem('Pet Care Jobs', stats['pet_care_jobs'] ?? 0),
                _buildStatItem('Housekeeping Jobs', stats['housekeeping_jobs'] ?? 0),
                const SizedBox(height: 10),
                
                // Current user
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Current User:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF130160),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stats['current_user'] ?? 'Not logged in',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                
                // Close button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      isDialogOpen = false;
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF130160),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ).then((_) {
        // Make sure to set dialog state to closed when dialog is dismissed
        isDialogOpen = false;
      });
    } catch (e) {
      // Make sure to reset dialog state on error
      isDialogOpen = false;
      print('Error showing user stats: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }
  
  // Build a stat item with purple circular background
  static Widget _buildStatItem(String name, int count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 15),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF130160),
            ),
          ),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE4DDFF),
              shape: BoxShape.circle,
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF130160),
              ),
            ),
          ),
        ],
      ),
    );
  }
} 