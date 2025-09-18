import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mobile_assignmt/Profile/changePassword.dart';
import 'package:mobile_assignmt/Profile/editBasicInformation_JobSeeker.dart';
import 'package:mobile_assignmt/Profile/jobRelatedInfo.dart';
import 'package:mobile_assignmt/auth/login.dart';
import '../Theme/app_theme.dart';
import '../components/seeker_bottom_nav_bar.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = FirebaseAuth.instance.currentUser;
  Uint8List? _profileImage;
  String _name = "";
  String _location = "";

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Widget _buildHeader() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppTheme.mainBtnColor,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 55,
                  backgroundImage: _profileImage != null
                      ? MemoryImage(_profileImage!)
                      : AssetImage('assets/images/defaultProfile.png') as ImageProvider,
                ),
                SizedBox(height: 8),
                Text(
                  _name,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.whiteColor),
                ),
                Text(
                  _location,
                  style: TextStyle(color: AppTheme.whiteColor),
                ),
                SizedBox(height: 10,)
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _logout() async {
    await FirebaseAuth.instance.signOut();

    await Future.delayed(Duration(seconds: 1));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Logged out successfully')),
    );
    await Future.delayed(Duration(seconds: 1));
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/', // Root route where AuthGate is mounted
          (route) => false, // Remove all routes
    ); // Change route
  }

  void _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Delete Account"),
        content: Text("Are you sure you want to delete your account? This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancel")),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final uid = user?.uid;
        if (uid != null) {
          // Delete user document from Firestore
          await FirebaseFirestore.instance.collection('users').doc(uid).delete();
        }

        // Show confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Account deleted")),
        );

        // Delete user from Firebase Authentication
        await user?.delete();

        // Navigate to login screen
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => LoginScreen()),
              (route) => false,
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString()}")),
        );
      }
    }
  }

  Widget _buildListTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      minTileHeight: 60,
      leading: Icon(icon, color: Colors.orange),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w500, fontSize: 16)),
      trailing: Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }

  Future<void> _loadUserProfile() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('No user is signed in');
        return;
      }

      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (!doc.exists) {
        print('User profile not found');
        return;
      }

      final data = doc.data();
      if (data == null) {
        print('No data in user profile');
        return;
      }

      String? profileImageBase64 = data['profileImage'];

      setState(() {
        _name = data['full_name'] ?? '';
        _location = data['location'] ?? '';
      });

      if (profileImageBase64 != null && profileImageBase64.isNotEmpty) {
        try {
          final image = base64Decode(profileImageBase64);
          setState(() {
            _profileImage = image;
          });
        } catch (e) {
          print('Error decoding base64 image: $e');
          setState(() {
            _profileImage = null;
          });
        }
      } else {
        setState(() {
          _profileImage = null;
        });
      }
    } catch (e) {
      print('Failed to load user profile: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.mainBtnColor,
      ),
      backgroundColor: AppTheme.backgroundColor,
       body: SingleChildScrollView(
         child: Column(
           children: [
              Container(
                width: double.infinity,
                color: AppTheme.mainBtnColor,
              ),
              _buildHeader(),
             SizedBox(height: 15,),
             Column(
               children: [
                 _buildListTile(Icons.person, "Personal Profile", () {
                   Navigator.push(
                     context, MaterialPageRoute(builder: (_) => EditBasicInformationPage_JobSeeker())
                 );}),
                 _buildListTile(Icons.vpn_key, "Change Password", () {
                   Navigator.push(
                       context, MaterialPageRoute(builder: (_) => ChangePasswordPage())
                   );
                 }),
                 _buildListTile(Icons.favorite_border, "Job Related Information", () {
                   Navigator.push(
                       context, MaterialPageRoute(builder: (_) => JobRelatedInfo())
                   );
                 }),
                 _buildListTile(Icons.credit_card, "Delete Account", _deleteAccount),
               ],
             ),
             Container(
               height: 175,
             ),
             Padding(
               padding: const EdgeInsets.symmetric(vertical: 20),
               child: ElevatedButton(
                 onPressed: _logout,
                 style: ElevatedButton.styleFrom(
                   backgroundColor: Colors.grey.shade300,
                   foregroundColor: Colors.black,
                   shape: StadiumBorder(),
                   padding: EdgeInsets.symmetric(horizontal: 80, vertical: 14),
                 ),
                 child: Text("Logout", style: TextStyle(fontWeight: FontWeight.bold)),
               ),
             ),



          ],
        ),
      ),
      bottomNavigationBar: SeekerBottomNavBar(index: 3),
    );
  }
}