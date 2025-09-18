import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../Screens/edit_profile_screen.dart';
import '../Screens/change_password_screen.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../services/user_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'job_posting_dashboard_screen.dart';
import '../services/job_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../components/provider_bottom_nav_bar.dart';
import 'dart:async';
import 'profile_image_history_screen.dart';

class JobProviderProfileScreen extends StatefulWidget {
  const JobProviderProfileScreen({super.key});

  @override
  State<JobProviderProfileScreen> createState() => _JobProviderProfileScreenState();
}

class _JobProviderProfileScreenState extends State<JobProviderProfileScreen> {
  File? _profileImage;
  final UserService _userService = UserService();
  bool _isLoading = true;
  String? _profileImageBase64;
  String _userName = '';
  String _userLocation = '';
  int _totalPostedJobs = 0;
  int _daysJoined = 0;
  
  // Stream subscription for job count changes
  StreamSubscription? _jobCountSubscription;
  
  final TextEditingController _deleteConfirmController = TextEditingController();
  
  @override
  void dispose() {
    _deleteConfirmController.dispose();
    _jobCountSubscription?.cancel();
    super.dispose();
  }
  
  @override
  void initState() {
    super.initState();
    _loadUserProfile();
    _loadUserStats();
    
    // Listen for job count changes
    _jobCountSubscription = JobService.jobCountChanged.listen((_) {
      // Refresh the stats when job count changes
      _loadUserStats();
    });
  }
  
  // Show delete account confirmation dialog
  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            'Delete Account',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF130160),
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete your account? This action is irreversible.',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 20),
              TextField(
                controller: _deleteConfirmController,
                decoration: InputDecoration(
                  hintText: "Type 'Delete' to confirm",
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _deleteConfirmController.clear();
                Navigator.of(context).pop();
              },
              style: TextButton.styleFrom(
                foregroundColor: Color(0xFF130160),
              ),
              child: Text('CANCEL'),
            ),
            TextButton(
              onPressed: () {
                if (_deleteConfirmController.text.trim() == 'Delete') {
                  _deleteAccount();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Please type 'Delete' to confirm account deletion"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.red.shade100,
                foregroundColor: Colors.red.shade800,
              ),
              child: Text('DELETE'),
            ),
          ],
        );
      },
    );
  }
  
  // Delete user account from Firebase
  Future<void> _deleteAccount() async {
    Navigator.pop(context); // Close the dialog
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      User? user = FirebaseAuth.instance.currentUser;
      
      if (user != null) {
        try {
          // First, delete user data from Firestore
          await _userService.deleteUserData();
          
          // Delete the user from Firebase Authentication
          await user.delete();
          
          // Account is now deleted - the user is automatically logged out
          // Show success message and navigate to login screen
          _handleSuccessfulDeletion();
        } on FirebaseAuthException catch (authError) {
          if (authError.code == 'requires-recent-login') {
            // Handle requires-recent-login error
            setState(() {
              _isLoading = false;
            });
            
            // Show dialog with option to logout and return to login screen
            _showReauthenticationRequiredDialog();
          } else {
            throw authError; // Rethrow other Firebase auth errors to be caught below
          }
        }
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting account: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  // Show dialog when reauthentication is required
  void _showReauthenticationRequiredDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            'Reauthentication Required',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF130160),
              fontSize: 18,
            ),
          ),
          content: Text(
            'For security reasons, you  will be taken to the login screen.',
            style: TextStyle(
              fontSize: 14, 
              color: Colors.black87,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              style: TextButton.styleFrom(
                foregroundColor: Color(0xFF130160),
              ),
              child: Text('CANCEL'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext); // Close dialog
                
                // Sign the user out
                await FirebaseAuth.instance.signOut();
                
                // Navigate to login screen
                Navigator.of(context).pushNamedAndRemoveUntil(
                  '/', // Root route where AuthGate is mounted
                  (route) => false, // Remove all previous routes
                );
              },
              style: TextButton.styleFrom(
                backgroundColor: Color(0xFF130160),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text(
                'GO TO LOGIN',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ],
          actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        );
      },
    );
  }
  
  // Handle successful account deletion
  void _handleSuccessfulDeletion() {
    // Navigate to auth gate to show sign-in screen and clear all previous routes
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/', // Root route where AuthGate is typically mounted
      (route) => false,
    );
    
    // Show success message after navigation so it appears on the login screen
    // Use a short delay to ensure the message appears after navigation
    Future.delayed(Duration(milliseconds: 300), () {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your account has been deleted successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    });
  }
  
  // Method to load user profile data from Firestore
  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // Ensure join date is recorded
      await _userService.ensureJoinDateExists();
      
      final userData = await _userService.getUserProfile();
      
      print('JOB PROVIDER PROFILE: Loading user profile');
      if (userData != null) {
        print('Received user data with keys: ${userData.keys.join(", ")}');
        if (userData.containsKey('full_name')) {
          print('full_name exists: ${userData['full_name']}');
        } else {
          print('full_name key NOT found');
        }
        if (userData.containsKey('fullName')) {
          print('fullName exists (mapped for UI): ${userData['fullName']}');
        } else {
          print('fullName key NOT found');
        }
        
        setState(() {
          // fullName is mapped internally from full_name in getUserProfile
          _userName = userData['fullName'] ?? 'No Name';
          // Only set location if it exists and is not empty
          if (userData['location'] != null && userData['location'].toString().isNotEmpty) {
            _userLocation = userData['location'];
          } else {
            _userLocation = '';
          }
          _profileImageBase64 = userData['profileImageBase64'];
          // Clear any local file image when loading from Firestore
          _profileImage = null;
          
          print('Profile loaded with name: $_userName');
        });
      } else {
        print('userData is null');
      }
    } catch (e) {
      print('Error loading user profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading profile: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
  
  // Method to pick image from gallery and update in Firestore
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512, // Match the resize parameters in UserService
      maxHeight: 512,
      imageQuality: 85,
    );
    
    if (image != null) {
      setState(() {
        _isLoading = true;
      });
      
      try {
        final File imageFile = File(image.path);
        setState(() {
          _profileImage = imageFile;
          // Clear base64 image while new image is being processed
          _profileImageBase64 = null;
        });
        
        // Use the new updateProfileImageOnly method
        final success = await _userService.updateProfileImageOnly(imageFile);
          
          if (success) {
            // Reload the profile to get the new base64 image
            await _loadUserProfile();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile image updated successfully')),
            );
          } else {
            throw Exception('Failed to save profile image');
        }
      } catch (e) {
        print('Error updating profile image: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update profile image: $e')),
        );
        // Reload profile to restore previous image
        await _loadUserProfile();
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Load user stats: total posted jobs and days joined
  Future<void> _loadUserStats() async {
    try {
      // Get total posted jobs count (these are already only active jobs)
      final userJobs = await JobService.getCurrentUserJobs();
      
      // Get user account creation date
      final User? currentUser = FirebaseAuth.instance.currentUser;
      DateTime? creationDate;
      
      if (currentUser != null) {
        // Try to get creation time from Firebase Auth
        creationDate = currentUser.metadata.creationTime;
        
        // If not available, try to get from Firestore
        if (creationDate == null) {
          final userData = await _userService.getUserProfile();
          if (userData != null && userData['joinDate'] != null) {
            creationDate = (userData['joinDate'] as Timestamp).toDate();
          }
        }
      }
      
      // Calculate days joined
      int daysJoined = 1; // Default if we can't calculate
      if (creationDate != null) {
        final difference = DateTime.now().difference(creationDate);
        daysJoined = difference.inDays + 1; // +1 to include today
      }
      
      // Update state
      setState(() {
        _totalPostedJobs = userJobs.length;
        _daysJoined = daysJoined;
      });
      
      print('Updated job stats: Total posted jobs: $_totalPostedJobs');
    } catch (e) {
      print('Error loading user stats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF130160)))
        : SafeArea(
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Purple wave background with avatar
                Container(
                  height: 250,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Color(0xFF130160),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                      // Avatar
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white,
                          backgroundImage: _profileImage != null ? FileImage(_profileImage!) : null,
                          child: _profileImage == null 
                            ? (_profileImageBase64 != null
                                ? SizedBox(
                                    width: 80,
                                    height: 80,
                                    child: UserService.base64ToImage(_profileImageBase64!),
                                  )
                                : const Icon(
                                  Icons.person,
                                  size: 40,
                                  color: Color(0xFF130160),
                                  ))
                              : null,
                        ),

                      // Name & location
                      if (_userName.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          _userName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        if (_userLocation.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          _userLocation,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                        ],
                        const SizedBox(height: 10),
                      ] else ...[
                        const SizedBox(height: 20),
                      ],

                      // Profile image buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Change image button
                          ElevatedButton(
                            onPressed: _pickImage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                            child: Text(
                              (_profileImage == null && _profileImageBase64 == null)
                                  ? 'Change profile'
                                  : 'Change image',
                            ),
                          ),
                          
                          // Image history button
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ProfileImageHistoryScreen(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.history,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: const Text('Image History'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white.withOpacity(0.2),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Stats section
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        spreadRadius: 2,
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Total Hired (default 0)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '$_totalPostedJobs',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF130160),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Total Posted Jobs',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Vertical divider
                      Container(
                        height: 50,
                        width: 1,
                        color: Colors.grey.withOpacity(0.3),
                      ),
                      // Days Joined (default 1)
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              '$_daysJoined',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF130160),
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Days Joined',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 15),
                
                // Options list
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      // Personal Profile
                      Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        shadowColor: Colors.grey.withOpacity(0.2),
                        child: ListTile(
                          leading: Icon(
                            Icons.person_outline,
                            color: Colors.orange,
                            size: 26,
                          ),
                          title: const Text(
                            'Personal Profile',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF130160),
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                          onTap: () {
                            // Navigate to edit profile screen
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const EditProfileScreen(),
                              ),
                            ).then((refreshNeeded) {
                              // If refreshNeeded is true or null (for backward compatibility), reload profile data
                              if (refreshNeeded != false) {
                                _loadUserProfile();
                                _loadUserStats(); // Also refresh stats
                              }
                            });
                          },
                        ),
                      ),
                      
                      // Change Password
                      Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        shadowColor: Colors.grey.withOpacity(0.2),
                        child: ListTile(
                          leading: Icon(
                            Icons.key,
                            color: Colors.orange,
                            size: 26,
                          ),
                          title: const Text(
                            'Change Password',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF130160),
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                          onTap: () {
                            // Navigate to Change Password screen
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const ChangePasswordScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      
                      // Job Posting Dashboard
                      Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        shadowColor: Colors.grey.withOpacity(0.2),
                        child: ListTile(
                          leading: Icon(
                            Icons.work_outline,
                            color: Colors.orange,
                            size: 26,
                          ),
                          title: const Text(
                            'View My Posts',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF130160),
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                          onTap: () {
                            // Navigate to Job Posting Dashboard
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const JobPostingDashboardScreen(),
                              ),
                            ).then((_) {
                              // Refresh job stats when returning from dashboard
                              _loadUserStats();
                            });
                          },
                        ),
                      ),
                      
                      // Delete Account
                      Card(
                        color: Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        shadowColor: Colors.grey.withOpacity(0.2),
                        child: ListTile(
                          leading: Icon(
                            Icons.delete_forever,
                            color: Colors.orange,
                            size: 26,
                          ),
                          title: const Text(
                            'Delete Account',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF130160),
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 18),
                          onTap: () {
                            _showDeleteAccountDialog();
                          },
                        ),
                      ),
                      
                      // Logout button
                      Container(
                        margin: const EdgeInsets.only(bottom: 20, top: 20),
                        width: double.infinity,
                        height: 50,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () async {
                            // Handle logout
                              try {
                                // Show a loading indicator
                                setState(() {
                                  _isLoading = true;
                                });
                                
                                // Sign out the user
                                await FirebaseAuth.instance.signOut();
                                
                                // Navigate to auth gate (root route) and clear all previous routes
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  '/', // Root route where AuthGate is mounted
                                  (route) => false, // Remove all routes
                                );
                              } catch (e) {
                                // Hide loading indicator
                                setState(() {
                                  _isLoading = false;
                                });
                                
                                // Show error message
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error signing out: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            },
                            splashColor: const Color(0xFF130160).withOpacity(0.1),
                            highlightColor: Colors.transparent,
                            borderRadius: BorderRadius.circular(30),
                            child: Ink(
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(30),
                            ),
                              child: const Center(
                                child: Text(
                            'Logout',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF130160),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      
      // Bottom navigation bar as per design
      bottomNavigationBar: const ProviderBottomNavBar(
        index: 4, // Profile tab is selected
      ),
    );
  }
} 