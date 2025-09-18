import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/job_service.dart';
import '../services/job_data_service.dart';
import '../services/image_service.dart';
import '../services/user_service.dart';
import '../widgets/custom_calendar.dart';
import '../components/provider_bottom_nav_bar.dart';
import '../widgets/form_widgets.dart';
import '../widgets/list_input_field.dart';
import '../widgets/image_upload_widget.dart';
import '../widgets/date_picker_field.dart';
import '../widgets/time_picker_field.dart';
import '../utils/dialog_utils.dart';
import './find_job_screen.dart';

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key});

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  // Form field values
  String? selectedJobCategory;
  String? selectedJobType;
  String? selectedState;
  String? selectedCity;
  String? selectedNumberOfPeople;
  String? selectedDuties;

  // Form controllers
  final TextEditingController dateController = TextEditingController();
  final TextEditingController startTimeController = TextEditingController();
  final TextEditingController endTimeController = TextEditingController();
  final TextEditingController salaryController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController postTitleController = TextEditingController();
  final TextEditingController newAgeController = TextEditingController();
  final TextEditingController newPetTypeController = TextEditingController();

  // Time selection
  TimeOfDay? _selectedStartTime;
  TimeOfDay? _selectedEndTime;

  // Lists for multiple entries
  List<String> ageEntries = [];
  List<String> petTypeEntries = [];

  // Map of state to cities
  final Map<String, List<String>> stateCities = {
    'Kuala Lumpur': ['Bukit Bintang', 'Setapak', 'Kepong', 'Cheras', 'Bangsar'],
    'Perlis': ['Kangar', 'Arau', 'Kuala Perlis', 'Padang Besar', 'Beseri'],
    'Kedah': ['Alor Setar', 'Sungai Petani', 'Kulim', 'Jitra', 'Baling'],
    'Penang': ['George Town', 'Butterworth', 'Bukit Mertajam', 'Balik Pulau', 'Bayan Lepas'],
    'Perak': ['Ipoh', 'Taiping', 'Teluk Intan', 'Batu Gajah', 'Lumut'],
    'Selangor': ['Shah Alam', 'Petaling Jaya', 'Klang', 'Subang Jaya', 'Ampang'],
    'Negeri Sembilan': ['Seremban', 'Port Dickson', 'Nilai', 'Bahau', 'Kuala Pilah'],
    'Malacca': ['Malacca City', 'Ayer Keroh', 'Alor Gajah', 'Jasin', 'Masjid Tanah'],
    'Johor': ['Johor Bahru', 'Batu Pahat', 'Muar', 'Kluang', 'Segamat'],
    'Kelantan': ['Kota Bharu', 'Pasir Mas', 'Tumpat', 'Gua Musang', 'Tanah Merah'],
    'Terengganu': ['Kuala Terengganu', 'Dungun', 'Kemaman', 'Kuala Berang', 'Marang'],
    'Pahang': ['Kuantan', 'Temerloh', 'Bentong', 'Jerantut', 'Raub'],
  };

  // Date selection
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // Image selection
  List<File> _selectedImages = [];
  List<Uint8List> _webImages = [];

  // Form validation
  final _formKey = GlobalKey<FormState>();
  String? _jobCategoryError;
  String? _jobTypeError;
  String? _stateError;
  String? _cityError;
  String? _numberOfPeopleError;
  String? _dutiesError;
  bool _salaryHasError = false;
  String? _dateError;

  // Keys for form fields
  final GlobalKey<FormFieldState> _salaryFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _postTitleFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _jobCategoryFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _jobTypeFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _stateFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _cityFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _numberOfPeopleFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _dutiesFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _dateFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _startTimeFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _endTimeFieldKey = GlobalKey<FormFieldState>();

  // Update hint style and title style to be consistent with Malaysia field
  final TextStyle hintStyle = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,  // Medium weight like Malaysia field
    color: Color(0xFF8F92A1),
  );
  final TextStyle titleStyle = const TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: 16,
    color: Color(0xFF130160),
  );
  final TextStyle inputTextStyle = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500, // Medium weight like Malaysia field
    color: Color(0xFF130160),
  );

  final TextStyle errorTextStyle = TextStyle(
    color: Colors.red.shade700,
    fontWeight: FontWeight.w500,
    fontSize: 13,
  );

  @override
  Widget build(BuildContext context) {
    // Determine if job type is hourly
    bool isHourlySalary = selectedJobType == 'Part-time' || selectedJobType == 'One-time';

    return Scaffold(
      backgroundColor: Color(0xFFFEF7FF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFF130160),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Post A Job',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Post Title
                      FormWidgets.buildRequiredTextField(
                        context,
                        'Post Title',
                        'Write the title of your post here...',
                        controller: postTitleController,
                        fieldKey: _postTitleFieldKey,
                      ),

                      // Job Category Dropdown
                      FormWidgets.buildDropdown(
                        context,
                        'Job Category',
                        selectedJobCategory,
                        ['Child Care', 'Pet Care', 'Housekeeping'],
                            (value) {
                          setState(() {
                            // Reset age entries when changing job category
                            if (selectedJobCategory != value && value == 'Child Care') {
                              ageEntries = [];
                              newAgeController.clear();
                            }

                            selectedJobCategory = value;
                            selectedNumberOfPeople = null;
                          });
                        },
                        'assets/images/job_category.png',
                        fieldKey: _jobCategoryFieldKey,
                      ),

                      // Job Type Dropdown
                      FormWidgets.buildDropdown(
                        context,
                        'Job Types',
                        selectedJobType,
                        ['Full-time', 'Part-time', 'One-time'],
                            (value) {
                          setState(() {
                            // Clear salary field when job type changes to avoid confusion
                            if ((selectedJobType == 'Full-time' && (value == 'Part-time' || value == 'One-time')) ||
                                ((selectedJobType == 'Part-time' || selectedJobType == 'One-time') && value == 'Full-time')) {
                              salaryController.clear();
                            }
                            selectedJobType = value;
                          });
                        },
                        'assets/images/job_type.png',
                        fieldKey: _jobTypeFieldKey,
                      ),

                      // State Dropdown
                      FormWidgets.buildDropdown(
                        context,
                        'State',
                        selectedState,
                        ['Kuala Lumpur', 'Perlis', 'Kedah', 'Penang', 'Perak', 'Selangor', 'Negeri Sembilan', 'Malacca', 'Johor', 'Kelantan', 'Terengganu', 'Pahang'],
                            (value) {
                          setState(() {
                            selectedState = value;
                            selectedCity = null;
                          });
                        },
                        'assets/images/city_state.png',
                        fieldKey: _stateFieldKey,
                      ),

                      // City Dropdown
                      FormWidgets.buildDropdown(
                        context,
                        'City',
                        selectedCity,
                        selectedState != null ? stateCities[selectedState] ?? [] : [],
                            (value) => setState(() => selectedCity = value),
                        'assets/images/city_state.png',
                        fieldKey: _cityFieldKey,
                      ),

                      // Country field (non-editable)
                      _buildCountryField(),

                      const SizedBox(height: 16),

                      // Date field
                      DatePickerField(
                        controller: dateController,
                        focusedDay: _focusedDay,
                        selectedDay: _selectedDay,
                        allowPastDates: false,
                        fieldKey: _dateFieldKey,
                        onDateSelected: (selectedDay) {
                          setState(() {
                            _selectedDay = selectedDay;
                            _focusedDay = selectedDay;
                            dateController.text = "${selectedDay.day.toString().padLeft(2, '0')}/${selectedDay.month.toString().padLeft(2, '0')}/${selectedDay.year}";
                            dateController.selection = TextSelection.collapsed(offset: dateController.text.length);
                            // Clear date error when a date is selected
                            _dateError = null;
                            // Only validate this specific field
                            if (_dateFieldKey.currentState != null) {
                              _dateFieldKey.currentState!.validate();
                            }
                          });
                        },
                      ),

                      // Working Time field
                      WorkingTimeField(
                        startTimeController: startTimeController,
                        endTimeController: endTimeController,
                        selectedStartTime: _selectedStartTime,
                        selectedEndTime: _selectedEndTime,
                        startTimeFieldKey: _startTimeFieldKey,
                        endTimeFieldKey: _endTimeFieldKey,
                        onStartTimeSelected: (time) {
                          setState(() {
                            _selectedStartTime = time;
                          });
                        },
                        onEndTimeSelected: (time) {
                          setState(() {
                            _selectedEndTime = time;
                          });
                        },
                      ),

                      // Salary field
                      FormWidgets.buildSalaryField(
                        context,
                        salaryController,
                        _salaryFieldKey,
                        _salaryHasError,
                        isHourlySalary,
                            (val) {
                          if (_salaryFieldKey.currentState != null) {
                            _salaryFieldKey.currentState!.validate();
                          } else {
                            setState(() {});
                          }
                        },
                      ),

                      // Category specific fields
                      if (selectedJobCategory != null) ...[
                        const SizedBox(height: 16),
                        if (selectedJobCategory == 'Child Care') ...[
                          // Number of Children dropdown
                          FormWidgets.buildDropdown(
                            context,
                            'Number of Children',
                            selectedNumberOfPeople,
                            List.generate(10, (i) => '${i + 1}'),
                                (value) {
                              setState(() {
                                // Get the new number of children
                                int newNumberOfChildren = int.parse(value!);

                                // Check if we need to remove excess age entries
                                if (ageEntries.length > newNumberOfChildren) {
                                  // Show warning dialog
                                  DialogUtils.showConfirmationDialog(
                                    context,
                                    'Reduce Age Entries?',
                                    'You have ${ageEntries.length} age entries, but selected $newNumberOfChildren ${newNumberOfChildren == 1 ? 'child' : 'children'}. This will remove the excess age entries.',
                                    () {}, // Empty function for onCancel (no longer used)
                                    () {
                                      setState(() {
                                        // Keep only the first n entries
                                        ageEntries = ageEntries.sublist(0, newNumberOfChildren);
                                        selectedNumberOfPeople = value;
                                      });
                                    },
                                  );
                                } else {
                                  // Just update the number of children if no conflicts
                                  selectedNumberOfPeople = value;
                                }
                              });
                            },
                            'assets/images/child.png',
                            fieldKey: _numberOfPeopleFieldKey,
                          ),

                          // Age input field
                          ListInputField(
                            label: 'Age of Children',
                            hintText: 'Enter age',
                            controller: newAgeController,
                            entries: ageEntries,
                            maxAllowedEntries: selectedNumberOfPeople != null ? int.parse(selectedNumberOfPeople!) : 10,
                            useNumbersOnly: true,
                            formatter: '{value} years old',
                            onAdd: (value) {
                              setState(() {
                                ageEntries.add(value);
                                newAgeController.clear();
                              });
                            },
                            onRemove: (index) {
                              setState(() {
                                ageEntries.removeAt(index);
                              });
                            },
                          ),
                        ] else if (selectedJobCategory == 'Pet Care') ...[
                          // Number of Pets dropdown
                          FormWidgets.buildDropdown(
                            context,
                            'Number of Pets',
                            selectedNumberOfPeople,
                            List.generate(10, (i) => '${i + 1}'),
                                (value) {
                              setState(() {
                                // Get the new number of pets
                                int newNumberOfPets = int.parse(value!);
                                
                                // Check if we need to remove excess pet type entries
                                if (petTypeEntries.length > newNumberOfPets) {
                                  // Show warning dialog
                                  DialogUtils.showConfirmationDialog(
                                    context,
                                    'Reduce Pet Type Entries?',
                                    'You have ${petTypeEntries.length} pet type entries, but selected $newNumberOfPets ${newNumberOfPets == 1 ? 'pet' : 'pets'}. This will remove the excess pet type entries.',
                                    () {}, // Empty function for onCancel (no longer used)
                                    () {
                                      setState(() {
                                        // Keep only the first n entries
                                        petTypeEntries = petTypeEntries.sublist(0, newNumberOfPets);
                                        selectedNumberOfPeople = value;
                                      });
                                    },
                                  );
                                } else {
                                  // Just update the number of pets if no conflicts
                                  selectedNumberOfPeople = value;
                                }
                              });
                            },
                            'assets/images/pet.png',
                            fieldKey: _numberOfPeopleFieldKey,
                          ),

                          // Pet type input field
                          ListInputField(
                            label: 'Type of Pet',
                            hintText: 'Enter pet type',
                            controller: newPetTypeController,
                            entries: petTypeEntries,
                            maxAllowedEntries: selectedNumberOfPeople != null ? int.parse(selectedNumberOfPeople!) : 10,
                            onAdd: (value) {
                              setState(() {
                                petTypeEntries.add(value);
                                newPetTypeController.clear();
                              });
                            },
                            onRemove: (index) {
                              setState(() {
                                petTypeEntries.removeAt(index);
                              });
                            },
                          ),
                        ] else if (selectedJobCategory == 'Housekeeping') ...[
                          // Number of Cleaners dropdown
                          FormWidgets.buildDropdown(
                            context,
                            'Number of Cleaners Need',
                            selectedNumberOfPeople,
                            List.generate(10, (i) => '${i + 1}'),
                                (value) => setState(() => selectedNumberOfPeople = value),
                            'assets/images/housekeeping.png',
                            fieldKey: _numberOfPeopleFieldKey,
                          ),

                          // Duties dropdown
                          FormWidgets.buildDropdown(
                            context,
                            'Duties',
                            selectedDuties,
                            ['General Cleaning', 'Kitchen Care', 'Bathroom Maintenance'],
                                (value) => setState(() => selectedDuties = value),
                            'assets/images/housekeeping.png',
                            fieldKey: _dutiesFieldKey,
                          ),
                        ],
                      ],

                      const SizedBox(height: 16),

                      // Description field
                      FormWidgets.buildDescriptionField(
                        context,
                        descriptionController,
                      ),

                      const SizedBox(height: 16),

                      // Image upload
                      ImageUploadWidget(
                        selectedImages: _selectedImages,
                        webImages: _webImages,
                        onImageAdded: (file) {
                          setState(() {
                            _selectedImages.add(file);
                          });
                        },
                        onWebImageAdded: (bytes) {
                          setState(() {
                            _webImages.add(bytes);
                          });
                        },
                        onImageRemoved: (index) {
                          setState(() {
                            if (kIsWeb) {
                              _webImages.removeAt(index);
                            } else {
                              _selectedImages.removeAt(index);
                            }
                          });
                        },
                      ),

                      const SizedBox(height: 10),

                      // Indicator for required fields
                      Center(
                        child: Text(
                          '* indicates must fill in field',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),

                      // Submit button
                      Container(
                        margin: const EdgeInsets.only(top: 30, bottom: 30),
                        width: double.infinity,
                        height: 50, // Fixed height for button
                        child: ElevatedButton(
                          onPressed: () => _submitForm(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1E0C4A),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 3,
                          ),
                          child: const Text(
                            'POST YOUR JOB',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
      // Add the bottom navigation bar
      bottomNavigationBar: const ProviderBottomNavBar(
        index: 2, // Post Job tab is selected
      ),
    );
  }

  void _submitForm(BuildContext context) async {
    if (_validateForm()) {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              SizedBox(width: 16),
              Text('Preparing to post your job...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // Fix subcollection structure first
      await _fixSubcollectionStructure();

      // Get current user ID
      final currentUserId = JobService.currentUserId;

      if (currentUserId == null) {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: User not logged in'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      // Show posting message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              SizedBox(width: 16),
              Text('Posting your job...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // Convert images to base64 strings
      List<String>? imagePaths;
      try {
        if (_selectedImages.isNotEmpty) {
          // Convert mobile images to base64 with compression
          imagePaths = await ImageService.compressAndConvertList(_selectedImages, quality: 70);
          print('Converted ${imagePaths.length} compressed images to base64');
        } else if (kIsWeb && _webImages.isNotEmpty) {
          // Convert web images to base64
          imagePaths = ImageService.webImagesToBase64List(_webImages);
          print('Converted ${imagePaths.length} web images to base64');
        }
      } catch (e) {
        print('Error converting images to base64: $e');

        // Check if this is an image size error
        if (e.toString().contains('1MB size limit')) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cannot post job: One or more images exceed 1MB size limit. Please select smaller images.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 5),
            ),
          );
          return;
        }

        // Other errors - continue without images
        imagePaths = null;
      }

      // Format working time
      String workingTime = '';
      if (startTimeController.text.isNotEmpty && endTimeController.text.isNotEmpty) {
        workingTime = '${startTimeController.text} - ${endTimeController.text}';
      }

      // Create job object with userId and isPreset properties
      final newJob = Job(
        title: postTitleController.text,
        date: dateController.text,
        timeType: selectedJobType == 'Full-time' ? 'Full time' :
        selectedJobType == 'Part-time' ? 'Part time' : 'One Time',
        workingTime: workingTime, // Add the working time
        children: _getChildrenText(),
        location: '$selectedCity, $selectedState',
        category: selectedJobCategory!,
        monthlySalary: selectedJobType == 'Full-time' ? int.parse(salaryController.text) : null,
        hourlySalary: selectedJobType != 'Full-time' ? int.parse(salaryController.text) : null,
        description: descriptionController.text,
        imagePaths: imagePaths,
        userId: currentUserId,  // Add the current user ID
        isPreset: false,        // This is a user-created job, not a preset
        createdAt: DateTime.now(), // Set creation timestamp
        status: "PENDING",
        id: '',
      );

      print('About to save job to Firestore...');

      JobService.saveJob(newJob).then((success) {
        if (success) {
          print('Job posted successfully');

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Job posted successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 3),
            ),
          );

          // Return to previous screen
          Navigator.pop(context);
        } else {
          // Show error message
          print('JobService.saveJob returned false');

          // Show a simple error message instead of the dialog
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error posting job. Please try again later.'),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 3),
            ),
          );
        }
      }).catchError((error) {
        // Show error message
        print('JobService.saveJob threw an exception: $error');

        final String errorString = error.toString();
        final bool isPermissionError = errorString.contains('permission-denied') ||
            errorString.contains('Permission denied');

        if (isPermissionError) {
          // Show simple permission error message and try legacy method
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permission denied error. Trying alternative method...'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
          _postJobLegacyOnly();
        } else {
          // Show generic error message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error posting job: ${error.toString()}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      });
    }
  }

  // Fix subcollection structure before posting job
  Future<void> _fixSubcollectionStructure() async {
    try {
      // Step 1: Make sure the user document exists
      await JobService.ensureUserStructureExists();

      // Step 2: Create temporary placeholder to ensure subcollection is visible
      await JobService.createVisibleSubcollection();

      // Step 3: Try to migrate any existing jobs (optional)
      final userService = UserService();
      await userService.migrateJobsToUserSubcollections();

      print('Subcollection structure ready for posting job');
    } catch (e) {
      print('Error fixing subcollection structure: $e');
      // Continue with job posting anyway
    }
  }

  // Post job using only the legacy method (fallback when subcollection fails)
  Future<void> _postJobLegacyOnly() async {
    // Show loading indicator
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            SizedBox(width: 16),
            Text('Using alternative posting method...'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    // Get current user ID
    final currentUserId = JobService.currentUserId;

    if (currentUserId == null) {
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: User not logged in'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    // Convert images to base64 strings
    List<String>? imagePaths;
    try {
      if (_selectedImages.isNotEmpty) {
        // Convert mobile images to base64 with compression
        imagePaths = await ImageService.compressAndConvertList(_selectedImages, quality: 70);
        print('Converted ${imagePaths.length} compressed images to base64');
      } else if (kIsWeb && _webImages.isNotEmpty) {
        // Convert web images to base64
        imagePaths = ImageService.webImagesToBase64List(_webImages);
        print('Converted ${imagePaths.length} web images to base64');
      }
    } catch (e) {
      print('Error converting images to base64: $e');

      // Check if this is an image size error
      if (e.toString().contains('1MB size limit')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cannot post job: One or more images exceed 1MB size limit. Please select smaller images.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
        return;
      }

      // Continue without images if there's other errors
      imagePaths = null;
    }

    // Format working time
    String workingTime = '';
    if (startTimeController.text.isNotEmpty && endTimeController.text.isNotEmpty) {
      workingTime = '${startTimeController.text} - ${endTimeController.text}';
    }

    // Create job object
    final newJob = Job(
      title: postTitleController.text,
      date: dateController.text,
      timeType: selectedJobType == 'Full-time' ? 'Full time' :
      selectedJobType == 'Part-time' ? 'Part time' : 'One Time',
      workingTime: workingTime, // Add the working time
      children: _getChildrenText(),
      location: '$selectedCity, $selectedState',
      category: selectedJobCategory!,
      monthlySalary: selectedJobType == 'Full-time' ? int.parse(salaryController.text) : null,
      hourlySalary: selectedJobType != 'Full-time' ? int.parse(salaryController.text) : null,
      description: descriptionController.text,
      imagePaths: imagePaths,
      userId: currentUserId,
      isPreset: false,
      createdAt: DateTime.now(),
      status: 'PENDING',
      id: '',
    );

    // Use JobDataService instead of JobService - this posts directly to the root 'jobs' collection
    JobDataService.saveJob(newJob).then((success) {
      if (success) {
        print('Job posted successfully (legacy method)');

        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Job posted successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Return to previous screen
        Navigator.pop(context);
      } else {
        // Show error message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error posting job. Please try again later.'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }).catchError((error) {
      print('JobDataService.saveJob threw an exception: $error');

      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${error.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    });
  }

  // Helper method to get image paths
  List<String>? _getImagePaths() {
    // For mobile
    if (!kIsWeb && _selectedImages.isNotEmpty) {
      return _selectedImages.map((image) => image.path).toList();
    }

    // For web, we would need to upload to Firebase Storage to get URLs
    // For simplicity, we'll return null for now
    // In a production app, you would upload these to Firebase Storage
    if (kIsWeb && _webImages.isNotEmpty) {
      // Return placeholder strings to indicate images exist
      return List.generate(_webImages.length, (index) => 'web_image_$index');
    }

    return null;
  }

  // Helper method to get children text based on job category
  String _getChildrenText() {
    if (selectedJobCategory == 'Child Care') {
      return '$selectedNumberOfPeople ${int.parse(selectedNumberOfPeople!) > 1 ? 'Children' : 'Child'}, ${ageEntries.join('/')}';
    } else if (selectedJobCategory == 'Pet Care') {
      return '$selectedNumberOfPeople ${int.parse(selectedNumberOfPeople!) > 1 ? 'Pets' : 'Pet'}, ${petTypeEntries.isNotEmpty ? petTypeEntries.join('/') : ''}';
    } else {
      return '$selectedNumberOfPeople ${int.parse(selectedNumberOfPeople!) > 1 ? 'Cleaners' : 'Cleaner'}, $selectedDuties';
    }
  }

  // Validates all form fields and returns true if the form is valid
  bool _validateForm() {
    setState(() {
      // Set error flags for all required fields
      _jobCategoryError = selectedJobCategory == null ? 'Please select a job category' : null;
      _jobTypeError = selectedJobType == null ? 'Please select a job type' : null;
      _stateError = selectedState == null ? 'Please select a state' : null;
      _cityError = selectedCity == null ? 'Please select a city' : null;
      _numberOfPeopleError = selectedNumberOfPeople == null ? 'Please select a number' : null;
      _dutiesError = (selectedJobCategory == 'Housekeeping' && selectedDuties == null) ? 'Please select a duty' : null;
      _dateError = dateController.text.isEmpty ? 'Please select a date' : null;
      
      // Validate all form fields only when submitting
      if (_jobCategoryFieldKey.currentState != null) _jobCategoryFieldKey.currentState!.validate();
      if (_jobTypeFieldKey.currentState != null) _jobTypeFieldKey.currentState!.validate();
      if (_stateFieldKey.currentState != null) _stateFieldKey.currentState!.validate();
      if (_cityFieldKey.currentState != null) _cityFieldKey.currentState!.validate();
      if (_numberOfPeopleFieldKey.currentState != null) _numberOfPeopleFieldKey.currentState!.validate();
      if (selectedJobCategory == 'Housekeeping' && _dutiesFieldKey.currentState != null) {
        _dutiesFieldKey.currentState!.validate();
      }
      if (_dateFieldKey.currentState != null) _dateFieldKey.currentState!.validate();
      if (_salaryFieldKey.currentState != null) _salaryFieldKey.currentState!.validate();
      if (_startTimeFieldKey.currentState != null) _startTimeFieldKey.currentState!.validate();
      if (_endTimeFieldKey.currentState != null) _endTimeFieldKey.currentState!.validate();
    });

    // Check that both start time and end time are filled or both are empty
    if ((startTimeController.text.isEmpty && endTimeController.text.isNotEmpty) ||
        (startTimeController.text.isNotEmpty && endTimeController.text.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in both start time and end time'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
      return false;
    }

    // Get the maximum allowed age entries
    int maxAllowedAges = 0;
    if (selectedJobCategory == 'Child Care' && selectedNumberOfPeople != null) {
      maxAllowedAges = int.parse(selectedNumberOfPeople!);
    }

    // Add the current age input if it's not empty and we haven't reached the maximum
    final currentAgeInput = newAgeController.text.trim();
    if (selectedJobCategory == 'Child Care' && currentAgeInput.isNotEmpty && ageEntries.length < maxAllowedAges) {
      final numericValue = currentAgeInput.replaceAll(RegExp(r'[^0-9]'), '');
      if (numericValue.isNotEmpty) {
        setState(() {
          ageEntries.add('$numericValue years old');
          newAgeController.clear();
        });
      }
    }

    // Add the current pet type input if it's not empty
    final currentPetTypeInput = newPetTypeController.text.trim();
    int maxAllowedPetTypes = 0;
    if (selectedJobCategory == 'Pet Care' && selectedNumberOfPeople != null) {
      maxAllowedPetTypes = int.parse(selectedNumberOfPeople!);
    }

    if (selectedJobCategory == 'Pet Care' && currentPetTypeInput.isNotEmpty && petTypeEntries.length < maxAllowedPetTypes) {
      setState(() {
        petTypeEntries.add(currentPetTypeInput);
        newPetTypeController.clear();
      });
    }

    if (!_formKey.currentState!.validate() ||
        _jobCategoryError != null ||
        _jobTypeError != null ||
        _stateError != null ||
        _cityError != null ||
        _numberOfPeopleError != null ||
        _dutiesError != null) {
      return false;
    }

    // Check if we have the correct number of age entries for Child Care category
    if (selectedJobCategory == 'Child Care') {
      // Check for no entries
      if (ageEntries.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least one child age'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return false;
      }

      // Check for too many entries
      if (ageEntries.length > maxAllowedAges) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Too many age entries. Please remove ${ageEntries.length - maxAllowedAges} entries to match the number of children'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
        return false;
      }
    }

    // Check if we have the correct number of pet type entries for Pet Care category
    if (selectedJobCategory == 'Pet Care') {
      // Check for no entries
      if (petTypeEntries.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please add at least one pet type'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
        return false;
      }
    }

    return true;
  }

  // Country field (non-editable)
  Widget _buildCountryField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Country',
              style: FormWidgets.titleStyle,
            ),
            Text(
              ' (Default)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF6E7191),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: Color(0xFFF7F5FF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(0xFF9E9E9E)),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 1,
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Image.asset('assets/images/malaysia_flag.png', width: 24, height: 14),
              const SizedBox(width: 10),
              const Text(
                  'Malaysia',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF130160),
                  )
              ),
              const Spacer(),
              // Add a lock icon to indicate it can't be changed
              Icon(
                Icons.lock_outline,
                size: 16,
                color: Color(0xFF6E7191),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20), // Increased spacing
      ],
    );
  }
}