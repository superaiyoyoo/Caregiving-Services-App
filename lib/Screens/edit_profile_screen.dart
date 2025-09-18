import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../widgets/custom_calendar.dart';
import 'location_tracking_screen.dart';
import '../services/user_service.dart';
import '../services/profile_image_history_service.dart';
import 'profile_image_history_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  
  // Form validation state
  final _formKey = GlobalKey<FormState>();
  bool _autoValidate = false;
  Map<String, String> _validationErrors = {};
  
  String? selectedGender;
  String countryCode = '+60';
  File? _profileImage;
  String _locationText = ''; // Removed default location
  
  // Calendar variables
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  
  // Get current user's email
  final String? userEmail = FirebaseAuth.instance.currentUser?.email;
  
  // Add UserService instance
  final UserService _userService = UserService();
  
  // Add ProfileImageHistoryService instance
  final ProfileImageHistoryService _profileImageHistoryService = ProfileImageHistoryService();
  
  // Add loading state
  bool _isLoading = false;
  String? _profileImageBase64;
  
  @override
  void initState() {
    super.initState();
    // Initialize email controller with current user email
    _emailController.text = userEmail ?? '';
    // Load existing profile data
    _loadUserProfile();
  }
  
  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _dateController.dispose();
    _emailController.dispose();
    super.dispose();
  }
  
  // Method to pick image from gallery
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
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
  
  // View profile image history
  void _viewImageHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ProfileImageHistoryScreen(),
      ),
    );
  }
  
  // Method to show the calendar
  Future<void> _showCalendar() async {
    await showCustomCalendar(
      context: context,
      initialFocusedDay: _focusedDay,
      initialSelectedDay: _selectedDay,
      allowPastDates: true,
      onDateSelected: (selectedDay) {
        setState(() {
          _selectedDay = selectedDay;
          _focusedDay = selectedDay;
          _dateController.text = "${selectedDay.day.toString().padLeft(2, '0')}/${selectedDay.month.toString().padLeft(2, '0')}/${selectedDay.year}";
          // Clear validation error if exists
          if (_validationErrors.containsKey('dateOfBirth')) {
            _validationErrors.remove('dateOfBirth');
            setState(() {});
          }
                      });
                    },
    );
  }

  // Method to navigate to location tracking screen
  void _navigateToLocationTracking() async {
    print('Opening location tracking screen...');
    try {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LocationTrackingScreen(),
        ),
      );
      
      print('Returned from location screen with result: $result');
      
      // If the user selected a location, update the location text
      if (result != null && result is String && result.isNotEmpty) {
        print('Setting location: $result');
        setState(() {
          _locationText = result;
          // Clear validation error if exists
          if (_validationErrors.containsKey('location')) {
            _validationErrors.remove('location');
          }
        });
      } else {
        print('No location was selected or returned location was empty');
      }
    } catch (e) {
      print('Error in location selection: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error selecting location. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  // Validation method for form fields
  bool _validateForm() {
    _validationErrors.clear();
    bool isValid = true;
    
    // Validate Full Name
    if (_fullNameController.text.trim().isEmpty) {
      _validationErrors['fullName'] = 'Full name is required';
      isValid = false;
    }
    
    // Validate Date of Birth
    if (_dateController.text.trim().isEmpty) {
      _validationErrors['dateOfBirth'] = 'Date of birth is required';
      isValid = false;
    }
    
    // Validate Gender
    if (selectedGender == null) {
      _validationErrors['gender'] = 'Please select a gender';
      isValid = false;
    }
    
    // Validate Phone Number
    final phoneText = _phoneController.text.trim();
    if (phoneText.isEmpty) {
      _validationErrors['phone'] = 'Phone number is required';
      isValid = false;
    } else if (!RegExp(r'^[0-9]+$').hasMatch(phoneText)) {
      _validationErrors['phone'] = 'Phone number must contain only digits';
      isValid = false;
    } else if (phoneText.length < 7 || phoneText.length > 15) {
      _validationErrors['phone'] = 'Phone number must be between 7-15 digits';
      isValid = false;
    }
    
    // Validate Location
    if (_locationText.isEmpty) {
      _validationErrors['location'] = 'Please select a location';
      isValid = false;
    }
    
    setState(() {
      _autoValidate = true;
    });
    
    return isValid;
  }
  
  // Method to load user profile
  Future<void> _loadUserProfile() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final userData = await _userService.getUserProfile();
      
      print('EDIT PROFILE SCREEN: Loading user profile');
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
          // Using the mapped fullName field for UI display
          _fullNameController.text = userData['fullName'] ?? '';
          _dateController.text = userData['dateOfBirth'] ?? '';
          selectedGender = userData['gender'];
          _emailController.text = userData['email'] ?? userEmail ?? '';
          
          // Extract phone number without country code if it exists
          String phoneWithCode = userData['phoneNumber'] ?? '';
          if (phoneWithCode.startsWith('+60')) {
            _phoneController.text = phoneWithCode.substring(3); // Remove +60 prefix
          } else {
            _phoneController.text = phoneWithCode;
          }
          
          _locationText = userData['location'] ?? '';
          _profileImageBase64 = userData['profileImageBase64'];
          // Clear any local file image when loading from Firestore
          _profileImage = null;
          
          print('Profile loaded with name: ${_fullNameController.text}');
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
  
  // Method to save profile and validate
  void _saveProfile() async {
    print('Save profile button pressed');
    
    // First validate the form before proceeding
    if (!_validateForm()) {
      // Show validation error message
      print('Validation failed. Errors: $_validationErrors');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all required fields correctly'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      // At this point, validation has passed
      print('Validation passed. Attempting to save profile data:');
      print('- Full Name: ${_fullNameController.text.trim()}');
      print('- Date of Birth: ${_dateController.text.trim()}');
      print('- Gender: $selectedGender');
      print('- Phone: +60${_phoneController.text.trim()}');
      print('- Location: $_locationText');
      print('- Has Profile Image: ${_profileImage != null}');
      
      final phoneNumberWithCode = '+60${_phoneController.text.trim()}'; // Combine code and number
      
      // Save profile data without modifying email
      final success = await _userService.saveUserProfile(
        fullName: _fullNameController.text.trim(),
        dateOfBirth: _dateController.text.trim(),
        gender: selectedGender!,
        email: '', // Skip email in update
        phoneNumber: phoneNumberWithCode,
        location: _locationText,
        profileImage: _profileImage,
      );
      
      if (success) {
        // Show success message
        print('Profile saved successfully!');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Return to previous screen with refresh flag
        Navigator.pop(context, true);
      } else {
        // Show error message
        print('Failed to save profile');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update profile. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error updating profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Method to handle form field decoration with error styling
  InputDecoration getInputDecoration({
    required String fieldKey,
    required String hintText,
    Icon? suffixIcon,
  }) {
    final hasError = _validationErrors.containsKey(fieldKey);
    
    return InputDecoration(
      hintText: hintText,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: hasError
          ? const BorderSide(color: Colors.red, width: 1.0)
          : BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: hasError
          ? const BorderSide(color: Colors.red, width: 1.0)
          : BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: hasError
          ? const BorderSide(color: Colors.red, width: 1.0)
          : const BorderSide(color: Color(0xFF130160), width: 1.0),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.0),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Colors.red, width: 1.0),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
      // Don't use Flutter's built-in error display, we'll handle it manually
      errorText: null,
      suffixIcon: suffixIcon,
    );
  }

  // Method to show error message below a field
  Widget errorText(String fieldKey) {
    return _validationErrors.containsKey(fieldKey)
      ? Padding(
          padding: const EdgeInsets.only(top: 4, left: 4),
          child: Text(
            _validationErrors[fieldKey]!,
            style: const TextStyle(
              color: Colors.red,
              fontSize: 12,
            ),
          ),
        )
      : const SizedBox.shrink();
  }

  // Method to get border style for containers (gender, location)
  BoxDecoration getContainerDecoration(String fieldKey) {
    final hasError = _validationErrors.containsKey(fieldKey);
    
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: hasError
        ? Border.all(color: Colors.red, width: 1.0)
        : null,
      boxShadow: hasError 
        ? null 
        : [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
    );
  }

  // Wrapper for TextFormField to add card-like appearance
  Widget cardTextField({
    required String fieldKey,
    required Widget child,
  }) {
    final hasError = _validationErrors.containsKey(fieldKey);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: hasError
          ? null
          : [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F1F8),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF130160)))
        : SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Purple wave background with avatar
                Container(
                  height: 200,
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
                      // Avatar image (using selected image or base64 string or default icon)
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            backgroundImage: _profileImage != null 
                              ? FileImage(_profileImage!) 
                              : null,
                            child: _profileImage == null
                                ? (_profileImageBase64 != null
                                    ? SizedBox(
                                        width: 100,
                                        height: 100,
                                        child: UserService.base64ToImage(_profileImageBase64),
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 50,
                                        color: Color(0xFF130160),
                                      ))
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Avatar control buttons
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
                            onPressed: _viewImageHistory,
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
                
                const SizedBox(height: 20),
                
                // Form fields
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Full Name
                      formLabel('Full Name', true),
                      const SizedBox(height: 8),
                      cardTextField(
                        fieldKey: 'fullName',
                        child: TextFormField(
                          controller: _fullNameController,
                          keyboardType: TextInputType.text,
                          decoration: getInputDecoration(
                            fieldKey: 'fullName',
                            hintText: 'Enter name',
                          ),
                          onChanged: (value) {
                            if (_autoValidate && _validationErrors.containsKey('fullName')) {
                              setState(() {
                                _validationErrors.remove('fullName');
                              });
                            }
                          },
                        ),
                      ),
                      errorText('fullName'),
                      
                      const SizedBox(height: 20),
                      
                      // Date of Birth
                      formLabel('Date of Birth', true),
                      const SizedBox(height: 8),
                      cardTextField(
                        fieldKey: 'dateOfBirth',
                        child: TextFormField(
                          controller: _dateController,
                          readOnly: true,
                          decoration: getInputDecoration(
                            fieldKey: 'dateOfBirth',
                            hintText: 'Select date',
                            suffixIcon: const Icon(Icons.calendar_today, color: Color(0xFF130160)),
                          ),
                          onTap: _showCalendar,
                        ),
                      ),
                      errorText('dateOfBirth'),
                      
                      const SizedBox(height: 20),
                      
                      // Gender
                      formLabel('Gender', true),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          // Male option
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedGender = 'Male';
                                  if (_validationErrors.containsKey('gender')) {
                                    _validationErrors.remove('gender');
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: _validationErrors.containsKey('gender')
                                    ? Border.all(color: Colors.red, width: 1.0)
                                    : null,
                                  boxShadow: _validationErrors.containsKey('gender')
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.1),
                                          spreadRadius: 1,
                                          blurRadius: 3,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selectedGender == 'Male' ? Colors.orange : Colors.grey,
                                          width: 2,
                                        ),
                                        color: selectedGender == 'Male' ? Colors.orange : Colors.transparent,
                                      ),
                                      child: selectedGender == 'Male' 
                                          ? const Center(child: Icon(Icons.check, color: Colors.white, size: 16)) 
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      'Male',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          // Female option
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  selectedGender = 'Female';
                                  if (_validationErrors.containsKey('gender')) {
                                    _validationErrors.remove('gender');
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: _validationErrors.containsKey('gender')
                                    ? Border.all(color: Colors.red, width: 1.0)
                                    : null,
                                  boxShadow: _validationErrors.containsKey('gender')
                                    ? null
                                    : [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.1),
                                          spreadRadius: 1,
                                          blurRadius: 3,
                                          offset: const Offset(0, 1),
                                        ),
                                      ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selectedGender == 'Female' ? Colors.orange : Colors.grey,
                                          width: 2,
                                        ),
                                        color: selectedGender == 'Female' ? Colors.orange : Colors.transparent,
                                      ),
                                      child: selectedGender == 'Female' 
                                          ? const Center(child: Icon(Icons.check, color: Colors.white, size: 16))
                                          : null,
                                    ),
                                    const SizedBox(width: 10),
                                    const Text(
                                      'Female',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      errorText('gender'),
                      
                      const SizedBox(height: 20),
                      
                      // Email Address
                      formLabel('Email Address', true),
                      const SizedBox(height: 8),
                      cardTextField(
                        fieldKey: 'email',
                        child: TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          readOnly: true,
                          enabled: false,
                          decoration: getInputDecoration(
                            fieldKey: 'email',
                            hintText: 'Enter email',
                          ).copyWith(
                            fillColor: Colors.grey[100],
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (value) {
                            if (_autoValidate && _validationErrors.containsKey('email')) {
                              setState(() {
                                _validationErrors.remove('email');
                              });
                            }
                          },
                        ),
                      ),
                      errorText('email'),
                      
                      const SizedBox(height: 20),
                      
                      // Phone Number
                      formLabel('Phone Number', true),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Country code (fixed as +60)
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: _validationErrors.containsKey('phone')
                                ? Border.all(color: Colors.red, width: 1.0)
                                : null,
                              boxShadow: _validationErrors.containsKey('phone')
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.grey.withOpacity(0.1),
                                      spreadRadius: 1,
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                            child: Text(
                              '+60',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          // Phone number field
                          Expanded(
                            child: cardTextField(
                              fieldKey: 'phone',
                              child: TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.number,
                                decoration: getInputDecoration(
                                  fieldKey: 'phone',
                                  hintText: 'Enter phone number',
                                ),
                                maxLength: 15, // Set max length to 15
                                buildCounter: (context, {required currentLength, required isFocused, maxLength}) => null, // Hide the counter
                                onChanged: (value) {
                                  // Allow only numbers
                                  if (value.isNotEmpty && !RegExp(r'^[0-9]+$').hasMatch(value)) {
                                    _phoneController.text = value.replaceAll(RegExp(r'[^0-9]'), '');
                                    _phoneController.selection = TextSelection.fromPosition(
                                      TextPosition(offset: _phoneController.text.length),
                                    );
                                  }
                                  
                                  if (_autoValidate && _validationErrors.containsKey('phone')) {
                                    setState(() {
                                      _validationErrors.remove('phone');
                                    });
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      errorText('phone'),
                      
                      const SizedBox(height: 20),
                      
                      // Location tracking
                      formLabel('Location tracking', true),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: _validationErrors.containsKey('location')
                            ? Border.all(color: Colors.red, width: 1.0)
                            : null,
                          boxShadow: _validationErrors.containsKey('location')
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.1),
                                  spreadRadius: 1,
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              title: const Text(
                                'Select a location',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: const Icon(Icons.arrow_forward_ios, size: 20),
                              onTap: _navigateToLocationTracking,
                            ),
                            if (_locationText.isEmpty) 
                              Padding(
                                padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_off,
                                      color: _validationErrors.containsKey('location') ? Colors.red : Colors.grey,
                                      size: 16
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _validationErrors.containsKey('location')
                                          ? _validationErrors['location']!
                                          : 'No location selected. Tap to choose location.',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: _validationErrors.containsKey('location') ? Colors.red : Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Padding(
                                padding: const EdgeInsets.only(left: 10, right: 10, bottom: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on,
                                      color: Color(0xFF130160),
                                      size: 16
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        _locationText,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_validationErrors.containsKey('location'))
                        Padding(
                          padding: const EdgeInsets.only(top: 4, left: 4),
                          child: Text(
                            _validationErrors['location']!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontSize: 12,
                            ),
                          ),
                        ),

                      const SizedBox(height: 15),

                      Center(
                        child: Text(
                          '* indicates must fill in field',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      
                      const SizedBox(height: 30),
                      
                      // Save button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: _saveProfile,
                            splashColor: Colors.white.withOpacity(0.1),
                            highlightColor: Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            child: Ink(
                              decoration: BoxDecoration(
                                color: const Color(0xFF130160),
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF130160).withOpacity(0.3),
                                    spreadRadius: 0,
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Text(
                                  'SAVE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 10),

                      // Back button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              // Just go back without saving
                              Navigator.pop(context);
                            },
                            splashColor: const Color(0xFF130160).withOpacity(0.1),
                            highlightColor: Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            child: Ink(
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF7FF),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF130160),
                                  width: 2,
                                ),
                              ),
                              child: const Center(
                                child: Text(
                                  'BACK',
                                  style: TextStyle(
                                    color: Color(0xFF130160),
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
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
      ),
    );
  }
  
  // Helper to create form labels
  Widget formLabel(String label, bool isRequired) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(width: 5),
        if (isRequired)
          const Text(
            '*',
            style: TextStyle(
              color: Colors.red,
              fontSize: 16,
            ),
          ),
      ],
    );
  }
} 