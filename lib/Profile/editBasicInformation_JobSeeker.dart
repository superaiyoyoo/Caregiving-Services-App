import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/Profile/jobSeekerProfile.dart';
import 'jobRelatedInfo.dart';
import 'package:file_picker/file_picker.dart';
import '../theme/app_theme.dart';

class EditBasicInformationPage_JobSeeker extends StatefulWidget {
  const EditBasicInformationPage_JobSeeker({super.key});

  @override
  _EditBasicInformationPage_JobSeekerState createState() =>
      _EditBasicInformationPage_JobSeekerState();
}

class _EditBasicInformationPage_JobSeekerState extends State<EditBasicInformationPage_JobSeeker> {
  // Form key
  final _formKey = GlobalKey<FormState>();

  DateTime? selectedDate;
  List<PlatformFile> _pickedFiles = [];
  ImageProvider _pickedImage = AssetImage('assets/images/defaultProfile.png');

  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController educationController = TextEditingController();

  String selectedGender = 'Female';
  final userId = FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _loadFromDatabase();
  }

  @override
  Widget build(BuildContext context) {
    final dateText = selectedDate != null ? DateFormat('dd MMMM yyyy').format(selectedDate!) : 'Select Date';

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text('Edit Personal Information', style: TextStyle(color: AppTheme.whiteColor),),
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
        elevation: 0,
      ),
      body: Form(
        key: _formKey, // Assigning the form key
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppTheme.mainBtnColor,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              padding: EdgeInsets.only(bottom: 32),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundImage: _pickedImage,
                  ),
                  SizedBox(height: 12),
                  ElevatedButton(onPressed: () {
                    _pickImage();
                  }, child: const Text("Change Image")),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel("Full Name *"),
                    _buildTextField(
                      nameController, validator: _validateRequired, hintText: "Enter your full name"),

                    _buildLabel("Date of Birth *"),
                    _buildDatePickerField(),
                    _buildLabel("Gender *"),
                    _buildGenderSelector(),
                    _buildLabel("Email Address"),
                    _buildTextField(emailController, validator: _validateEmail, hintText: "Enter your email address", readOnly: true),
                    _buildLabel("Phone Number *"),
                    _buildPhoneInput(),
                    _buildLabel("Location (Approximate Area)*"),
                    _buildTextField(locationController, validator: _validateRequired, hintText: "Enter your location"),
                    _buildLabel("Education *"),
                    _buildTextField(educationController, maxLines: 3, validator: _validateRequired, hintText: "Enter your highest qualification"),
                    _buildLabel("Supporting Document(Academic Transcript) *"),
                    _buildUploadDocument(),
                    const SizedBox(height: 16),
                    Text("* indicated must fill in field", style: TextStyle(color: AppTheme.errorColor, fontSize: 12)),
                    const SizedBox(height: 20),
                    _buildSaveButton(context: context, formKey: _formKey, pickedFiles: _pickedFiles),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: TextStyle(fontWeight: FontWeight.w600)),
  );

  Widget _buildTextField(TextEditingController controller, {int maxLines = 1, String? Function(String?)? validator, String? hintText, bool readOnly = false}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      readOnly: readOnly,
      decoration: InputDecoration(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: readOnly ? Colors.grey.shade200 : AppTheme.whiteColor,
        hintText: hintText, // Add hint text
      ),
      validator: validator, // Add validator
    );
  }

  Widget _buildPhoneInput() {
    return Row(
      children: [
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
            color: Colors.white,
          ),
          child: const Text("+60", style: TextStyle(fontSize: 15)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: phoneController,
            validator: _validatePhoneNumber,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              TextInputFormatter.withFunction((oldValue, newValue) {
                // Extract digits only
                String digits = newValue.text.replaceAll(RegExp(r'\D'), '');

                // Format digits
                String formatted = '';
                if (digits.length <= 2) {
                  formatted = digits;
                } else if (digits.length <= 6) {
                  formatted = '${digits.substring(0, 2)}-${digits.substring(2)}';
                } else if (digits.length == 9) {
                  formatted = '${digits.substring(0, 2)}-${digits.substring(2, 5)} ${digits.substring(5)}';
                } else {
                  formatted = '${digits.substring(0, 2)}-${digits.substring(2, 6)} ${digits.substring(6, digits.length.clamp(6, 10))}';
                }

                // Calculate cursor position
                int cursorOffset = formatted.length - (oldValue.text.length - oldValue.selection.baseOffset);

                // Clamp to avoid crash
                cursorOffset = cursorOffset.clamp(0, formatted.length);

                return TextEditingValue(
                  text: formatted,
                  selection: TextSelection.collapsed(offset: cursorOffset),
                );
              }),
            ],
            decoration: InputDecoration(
              hintText: "12-123 4567",
              border: const OutlineInputBorder(),
              filled: true,
              fillColor: AppTheme.whiteColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDatePickerField() {
    return FormField<DateTime>(
      validator: (value) {
        if (selectedDate == null) {
          return 'Please select a date';
        }
        return null;
      },
      builder: (field) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () async {
                await _pickDate();
                field.didChange(selectedDate); // Mark field as changed
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(
                    color: field.hasError ? AppTheme.errorColor : Colors.grey.shade400,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Text(
                      selectedDate != null
                          ? DateFormat('yyyy-MM-dd').format(selectedDate!)
                          : 'Select a date',
                      style: TextStyle(fontSize: 16, color: selectedDate != null ? Colors.black : Colors.grey),
                    ),
                    Spacer(),
                    Icon(Icons.calendar_today_outlined, color: AppTheme.mainBtnColor),
                  ],
                ),
              ),
            ),
            if (field.hasError)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(field.errorText!, style: TextStyle(color: AppTheme.errorColor)),
              ),
          ],
        );
      },
    );
  }

  Future<void> _pickDate() async {
    final DateTime today = DateTime.now();
    final DateTime maxSelectableDate = DateTime(today.year - 18, today.month, today.day);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? maxSelectableDate,
      firstDate: DateTime(1900),
      lastDate: maxSelectableDate,
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Widget _buildGenderSelector() {
    return Row(
      children: [
        _buildGenderRadio("Male"),
        SizedBox(width: 16),
        _buildGenderRadio("Female"),
      ],
    );
  }

  Widget _buildGenderRadio(String gender) {
    final isSelected = selectedGender == gender;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedGender = gender),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blue.shade100 : AppTheme.whiteColor,
            border: Border.all(color: isSelected ? AppTheme.mainBtnColor : Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(gender),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: false,
      type: FileType.image,
    );

    if (result != null && result.files.isNotEmpty) {
      final filePath = result.files.first.path!;
      final file = File(filePath);

      // Set the picked image for display
      setState(() {
        _pickedImage = FileImage(file);
      });

      // Convert image to Base64 string
      final bytes = await file.readAsBytes();
      final base64Image = base64Encode(bytes);

      // 🔽 Save base64Image to Firestore or your database
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'profileImage': base64Image,
      });

    } else {
      setState(() {
        _pickedImage = AssetImage('img/defaultProfile.png');
      });
    }
  }

  Widget _buildUploadDocument() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: _pickFile,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade400),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.upload_file, color: Colors.grey),
                SizedBox(width: 8),
                Text(
                  'Click to upload document',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_pickedFiles.isNotEmpty)
          ..._pickedFiles.map((file) {
            return ListTile(
              title: Text(file.name),
              trailing: IconButton(
                icon: Icon(Icons.close, color: Colors.grey),
                onPressed: () {
                  setState(() {
                    _pickedFiles.remove(file);
                  });
                },
              ),
            );
          }).toList(),
      ],
    );
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['jpg', 'pdf', 'jpeg', 'png'],
    );

    if (result != null && result.files.isNotEmpty) {
      setState(() {
        _pickedFiles.addAll(result.files);
      });
    }
  }

  String? _validateRequired(String? value) {
    if (value == null || value.isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'This field is required';
    }
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (!emailRegex.hasMatch(value)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'This field is required';
    }

    // Remove spaces and dashes
    String cleanedValue = value.replaceAll(RegExp(r'[\s\-]'), '');

    // Check if the cleaned number has 9 to 11 digits
    if (cleanedValue.length < 9 || cleanedValue.length > 11) {
      return 'Please enter a valid phone number';
    }

    // Optional: Ensure it's all digits
    if (!RegExp(r'^\d+$').hasMatch(cleanedValue)) {
      return 'Phone number should contain only numbers';
    }

    return null;
  }

  Widget _buildSaveButton({
    required BuildContext context,
    required GlobalKey<FormState> formKey,
    required List<PlatformFile> pickedFiles,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () async {
          if (formKey.currentState?.validate() ?? false) {
            if (pickedFiles.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please upload at least one document')),
              );
              return;
            }

            await saveToDatabase();

            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ProfileScreen()),
            );
          }
        },
        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.mainBtnColor),
        child: Text("SAVE", style: TextStyle(color: AppTheme.whiteColor)),
      ),
    );
  }

  Future<void> saveToDatabase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("User not logged in")),
      );
      return;
    }

    final Map<String, dynamic> basicInfoData = {
      'full_name': nameController.text.trim(),
      'email': emailController.text.trim(),
      'phone': '+60 ${phoneController.text.trim()}',
      'location': locationController.text.trim(),
      'education': educationController.text.trim(),
      'gender': selectedGender,
      'dateOfBirth': selectedDate?.toIso8601String(),
      'documents': _pickedFiles.map((file) => file.name).toList(), // names only (for now)
      'timestamp': FieldValue.serverTimestamp(),
    };

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(basicInfoData, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Information saved successfully")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to save data: $e")),
      );
    }
  }

  Future<void> _loadFromDatabase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      // Fetch profile data from Firestore
      FirebaseFirestore.instance.collection('users').doc(user.uid).get().then((docSnapshot) {
        if (docSnapshot.exists) {
          final data = docSnapshot.data() as Map<String, dynamic>;

          // Fetch and decode profile image if available
          final base64Image = data['profileImage'];
          if (base64Image != null) {
            setState(() {
              _pickedImage = MemoryImage(base64Decode(base64Image));
            });
          }

          // Populate form fields with the user's data

          nameController.text = data['full_name'] ?? '';
          emailController.text = data['email'] ?? '';
          phoneController.text = data['phone']?.replaceAll('+60 ', '') ?? '';
          locationController.text = data['location'] ?? '';
          educationController.text = data['education'] ?? '';

          // Set gender
          setState(() {
            selectedGender = data['gender'] ?? 'Female';
          });

          // Set date of birth
          if (data['dateOfBirth'] != null) {
            setState(() {
              selectedDate = DateTime.parse(data['dateOfBirth']);
            });
          }

          setState(() {
            // Check if 'documents' exists and is a list, then map it to PlatformFile
            if (data['documents'] != null && data['documents'] is List) {
              _pickedFiles = (data['documents'] as List<dynamic>).map((docName) {
                return PlatformFile(name: docName, size: 0); // You might need to adjust based on your data
              }).toList();
            } else {
              _pickedFiles = [];
            }
          });

          emailController.text = FirebaseAuth.instance.currentUser?.email ?? "No email";
        }
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    locationController.dispose();
    educationController.dispose();
    super.dispose();
  }
}
