import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../components/seeker_bottom_nav_bar.dart';
import '../theme/app_theme.dart';

class JobRelatedInfo extends StatefulWidget {
  const JobRelatedInfo({super.key});
  @override
  _JobRelatedInfoState createState() => _JobRelatedInfoState();
}

class _JobRelatedInfoState extends State<JobRelatedInfo> {
  bool isEditingAbout = false;
  bool isEditingCare = false;
  bool isEditingLanguage = false;
  bool isEditingJobType = false;
  bool isEditingAvailability = false;
  bool isEditingMonthlySalary = false;
  bool isEditingHourlySalary = false;
  Set<DateTime> selectedDates = {}; // Set to store available dates for non-full-time users
  List<DateTime> unavailableDates = []; // List to store unavailable dates for full-time users
  DateTime focusedDay = DateTime.now();
  List<String> selectedLanguages = [];
  List<String> customLanguages = [];
  Uint8List? _profileImage;
  String _name = "";
  String _location = "";
  double _monthlySalary = 0.0;
  double _hourlySalary = 0.0;

  String aboutText = "";
  TextEditingController aboutController = TextEditingController();
  TextEditingController _monthlySalaryController = TextEditingController();
  TextEditingController _hourlySalaryController = TextEditingController();

  List<String> careProvided = ['Pet Care', 'Child Care', 'Housekeeping'];
  List<String> selectedCare = [];

  List<String> languageOptions = ['English', 'Mandarin', 'Malay'];
  TextEditingController customLanguageController = TextEditingController();

  List<String> jobTypes = ['Full Time', 'Part Time', 'One Time'];
  List<String> selectedJobTypes = ['Full Time'];

  bool get isFullTimeSelected => selectedJobTypes.contains('Full Time') &&
      !selectedJobTypes.contains('Part Time') &&
      !selectedJobTypes.contains('One Time');

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Job Related Information', style: TextStyle(color: AppTheme.whiteColor),),
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
        elevation: 0,
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              height: 10,
              width: double.infinity,
              color: AppTheme.mainBtnColor,
            ),
            _buildHeader(),
            Container(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  _buildAboutSection(),
                  _buildCareSection(),
                  _buildLanguageSection(),
                  _buildJobTypeSection(),
                  _buildAvailabilitySection(),
                  _buildSalarySection(),
                  Container(
                    width: 400,
                    height: 50,
                    child:ElevatedButton(
                      onPressed: _saveProfileData,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.mainBtnColor,
                      ),
                      child: Text("Save Profile", style: TextStyle(color: AppTheme.whiteColor),),
                    ),
                  )

                ],
              ),
            ),
          ],
        ),
      ),
bottomNavigationBar: SeekerBottomNavBar(index: 3),
    );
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

  Widget _buildAboutSection() {
    return _buildSection(
      titleWidget: Row(
        children: [
          Icon(Icons.person, color: AppTheme.mainBtnColor),
          const SizedBox(width: 8),
          const Text("About Me", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      isEditing: isEditingAbout,
      onEditPressed: () {
        setState(() {
          isEditingAbout = !isEditingAbout;
        });
      },
      child: isEditingAbout
          ? TextField(
        controller: aboutController,
        maxLines: 4,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          hintText: "Tell us about yourself...",
        ),
        onChanged: (value) => aboutText = value,
      )
          : Text(aboutText),
    );
  }

  Widget _buildCareSection() {
    return _buildSection(
      titleWidget: Row(
        children: [
          Icon(Icons.volunteer_activism, color: AppTheme.mainBtnColor),
          const SizedBox(width: 8),
          const Text("Care Provided", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      isEditing: isEditingCare,
      onEditPressed: () {
        setState(() => isEditingCare = !isEditingCare);
      },
      child: Wrap(
        spacing: 10,
        children: careProvided.map((care) {
          final isSelected = selectedCare.contains(care);
          return FilterChip(
            label: Text(care),
            selected: isSelected,
            onSelected: isEditingCare
                ? (bool selected) {
              setState(() {
                if (selected) {
                  selectedCare = [...selectedCare, care.trim()];
                } else {
                  selectedCare = selectedCare.where((c) => c != care.trim()).toList();
                }
              });
            }
                : null,
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLanguageSection() {
    return _buildSection(
      titleWidget: Row(
        children: [
          Icon(Icons.language, color: AppTheme.mainBtnColor),
          const SizedBox(width: 8),
          const Text("Language Skills", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      isEditing: isEditingLanguage,
      onEditPressed: () {
        setState(() => isEditingLanguage = !isEditingLanguage);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            children: [
              ...languageOptions.map((lang) {
                final isSelected = selectedLanguages.contains(lang);
                return FilterChip(
                  label: Text(lang),
                  selected: isSelected,
                  onSelected: isEditingLanguage
                      ? (bool selected) {
                    setState(() {
                      selected
                          ? selectedLanguages.add(lang)
                          : selectedLanguages.remove(lang);
                    });
                  }
                      : null,
                );
              }),

              // Show custom languages as FilterChips with same background as selected ones
              ...customLanguages.map((lang) {
                final isSelected = selectedLanguages.contains(lang);
                return FilterChip(
                  label: Text(lang),
                  selected: isSelected, // Custom language can also be marked as selected
                  onSelected: isEditingLanguage
                      ? (bool selected) {
                    setState(() {
                      // Custom language can also be added or removed from selected languages
                      selected
                          ? selectedLanguages.add(lang)
                          : selectedLanguages.remove(lang);
                    });
                  }
                      : null,
                );
              }),
            ],
          ),
          if (isEditingLanguage)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: customLanguageController,
                      decoration: const InputDecoration(
                        labelText: "Add custom language",
                        border: OutlineInputBorder(),
                      ),
                      enabled: isEditingLanguage,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      final newLang = customLanguageController.text.trim();
                      if (newLang.isNotEmpty &&
                          !customLanguages.contains(newLang) &&
                          !selectedLanguages.contains(newLang)) {
                        setState(() {
                          customLanguages.add(newLang);
                          customLanguageController.clear();
                        });
                      }
                    },
                    child: const Text("Add"),
                  )
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildJobTypeSection() {
    return _buildSection(
      titleWidget: Row(
        children: [
          Icon(Icons.work_outline, color: AppTheme.mainBtnColor),
          const SizedBox(width: 8),
          const Text("Job Type", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
      isEditing: isEditingJobType,
      onEditPressed: () {
        setState(() => isEditingJobType = !isEditingJobType);
      },
      child: Wrap(
        spacing: 10,
        children: jobTypes.map((type) {
          final isSelected = selectedJobTypes.contains(type);
          final isDisabled = isEditingJobType &&
              ((type == 'Full Time' && (selectedJobTypes.contains('Part Time') || selectedJobTypes.contains('One Time'))) ||
                  ((type == 'Part Time' || type == 'One Time') && selectedJobTypes.contains('Full Time')));
          return FilterChip(
            label: Text(type),
            selected: isSelected,
            backgroundColor: !isEditingJobType && isSelected
                ? Colors.grey.shade300
                : Colors.white,
            side: BorderSide(
              color: isDisabled
                  ? Colors.grey.shade300
                  : (isSelected ? Colors.blue.shade50 : Colors.grey.shade300),
            ),
            labelStyle: TextStyle(
              color: isDisabled
                  ? Colors.grey[600]
                  : (isSelected ? Colors.black : Colors.grey[800]),
            ),
            onSelected: isEditingJobType && !isDisabled
                ? (selected) {
              setState(() {
                if (selected) {
                  if (type == 'Full Time') {
                    selectedJobTypes.clear();
                    selectedJobTypes.add('Full Time');
                  } else if (!selectedJobTypes.contains('Full Time')) {
                    selectedJobTypes.add(type);
                  }
                } else {
                  selectedJobTypes.remove(type);
                }
              });
            }
                : null,
          );

        }).toList(),
      ),
    );
  }

  Widget _buildAvailabilitySection() {
    return _buildSection(
      titleWidget: Row(
        children: [
          Icon(Icons.calendar_today, color: AppTheme.mainBtnColor),
          const SizedBox(width: 8),
          Text(
            isFullTimeSelected ? "Unavailable Dates" : "Available Dates",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      isEditing: isEditingAvailability,
      onEditPressed: () {
        setState(() => isEditingAvailability = !isEditingAvailability);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TableCalendar(
            firstDay: DateTime.now(),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: focusedDay,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            onPageChanged: (newFocusedDay) {
              setState(() {
                focusedDay = newFocusedDay;
              });
            },
            selectedDayPredicate: (day) {
              final normalizedDay = DateTime(day.year, day.month, day.day);
              return isFullTimeSelected
                  ? unavailableDates.contains(normalizedDay)
                  : selectedDates.contains(normalizedDay);
            },
            onDaySelected: isEditingAvailability
                ? (selectedDay, _) {
              final normalizedDay = DateTime(selectedDay.year, selectedDay.month, selectedDay.day);
              setState(() {
                // Only collect available dates if the user is a full-time job seeker
                if (isFullTimeSelected) {
                  if (unavailableDates.contains(normalizedDay)) {
                    unavailableDates.remove(normalizedDay);
                  } else {
                    unavailableDates.add(normalizedDay);
                  }
                } else {
                  // For non-full-time users, use the existing selectedDates set for available dates
                  if (selectedDates.contains(normalizedDay)) {
                    selectedDates.remove(normalizedDay);
                  } else {
                    selectedDates.add(normalizedDay);
                  }
                }
              });
            }
                : null,

            calendarStyle: CalendarStyle(
              selectedDecoration: BoxDecoration(
                color: isEditingAvailability ? Colors.blue : Colors.grey,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: TextStyle(color: AppTheme.whiteColor),
            ),
          ),
          const SizedBox(height: 10),
          if (selectedDates.isEmpty && !isFullTimeSelected)
            Text("No available dates set."),
          if (unavailableDates.isEmpty && isFullTimeSelected)
            Text("No unavailable date is set.")
        ],
      ),
    );
  }

  Widget _buildSalarySection() {
    final isFullTime = selectedJobTypes.contains('Full Time');
    final isPartOrOneTime = selectedJobTypes.contains('Part Time') || selectedJobTypes.contains('One Time');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSection(
          titleWidget: Row(
            children: [
              Icon(Icons.attach_money, color: AppTheme.mainBtnColor),
              const SizedBox(width: 8),
              const Text("Monthly Salary", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          isEditing: isEditingMonthlySalary,
          onEditPressed: () {
            setState(() {
              isEditingMonthlySalary = !isEditingMonthlySalary;

              if (!isEditingMonthlySalary) {
                _monthlySalary = double.tryParse(_monthlySalaryController.text) ?? 0.0;

                // Reset hourly salary if job is Full Time only
                if (isFullTime && !isPartOrOneTime) {
                  _hourlySalary = 0.0;
                  _hourlySalaryController.text = '';
                }
              }
            });
          },

          child: isEditingMonthlySalary
              ? TextField(
            controller: _monthlySalaryController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: "Enter monthly salary",
            ),
            enabled: isFullTime, //Disable if not full-time
          )
              : Text(
            _monthlySalary == 0.0
                ? "Enter monthly salary"
                : _monthlySalary.toString(), // Display actual salary if available
          ),
        ),
        const SizedBox(height: 16),
        _buildSection(
          titleWidget: Row(
            children: [
              Icon(Icons.access_time, color: AppTheme.mainBtnColor),
              const SizedBox(width: 8),
              const Text("Hourly Salary", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          isEditing: isEditingHourlySalary,
          onEditPressed: () {
            setState(() {
              isEditingHourlySalary = !isEditingHourlySalary;

              if (!isEditingHourlySalary) {
                _hourlySalary = double.tryParse(_hourlySalaryController.text) ?? 0.0;

                // Reset monthly salary if job is Part/One Time only
                if (isPartOrOneTime && !isFullTime) {
                  _monthlySalary = 0.0;
                  _monthlySalaryController.text = '';
                }
              }
            });
          },

          child: isEditingHourlySalary
              ? TextField(
            controller: _hourlySalaryController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: "Enter hourly salary",
            ),
            enabled: isPartOrOneTime, // 🔒 Disable if full-time
          )
              : Text(
            _hourlySalary == 0.0
                ? "Enter hourly salary"
                : _hourlySalary.toString(), // Display actual salary if available
          ),
        ),
      ],
    );
  }


  Widget _buildSection({
    required Widget titleWidget,
    required bool isEditing,
    required VoidCallback onEditPressed,
    required Widget child,
  }) {
    return Card(
      color: AppTheme.whiteColor,
      margin: const EdgeInsets.symmetric(vertical: 10),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                titleWidget,
                IconButton(
                  icon: Icon(isEditing ? Icons.check : Icons.edit),
                  onPressed: onEditPressed,
                )
              ],
            ),
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    super.dispose();
    aboutController.dispose();
    customLanguageController.dispose();
  }

  Future<void> _saveProfileData() async {
      String errorMessage = '';

      if (aboutText.trim().isEmpty) {
        errorMessage += 'Please enter information about yourself.\n';
      }
      if (selectedCare.isEmpty) {
        errorMessage += 'Please select at least one type of care.\n';
      }
      if (selectedLanguages.isEmpty) {
        errorMessage += 'Please select at least one language.\n';
      }
      if (selectedJobTypes.isEmpty) {
        errorMessage += 'Please select at least one job type.\n';
      }
      if (isFullTimeSelected && unavailableDates.isEmpty) {
        errorMessage += 'Please set at least one unavailable date.\n';
      } else if (!isFullTimeSelected && selectedDates.isEmpty) {
        errorMessage += 'Please set at least one available date.\n';
      }

      if (isFullTimeSelected && (_monthlySalary == 0.0 || _monthlySalaryController.text.trim().isEmpty)) {
        errorMessage += 'Please enter a valid monthly salary.\n';
      }

      if (!isFullTimeSelected && (_hourlySalary == 0.0 || _hourlySalaryController.text.trim().isEmpty)) {
        errorMessage += 'Please enter a valid hourly salary.\n';
      }

      if (errorMessage.isNotEmpty) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text("Validation Error"),
            content: Text(errorMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text("OK"),
              ),
            ],
          ),
        );
        return;
      }

      // If validation passes, proceed to save the data
      // (Firebase saving logic here)
      print("All validations passed. Saving data...");


    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    String profileImageBase64 = _profileImage != null
        ? encodeImageToBase64(_profileImage!)
        : '';

    // Instead of using the controller values directly, use the stored class variables
    // that are properly updated when editing is completed
    final monthlySalaryToSave = _monthlySalary;
    final hourlySalaryToSave = _hourlySalary;

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'about': aboutText,
        'careProvided': selectedCare,
        'care_types': selectedCare,
        'languages': selectedLanguages,
        'jobTypes': selectedJobTypes,
        'availabilityDates': selectedJobTypes.contains('Full Time')
            ? unavailableDates.map((d) => d.toIso8601String()).toList()
            : selectedDates.map((d) => d.toIso8601String()).toList(),
        'lastUpdated': DateTime.now(),
        'monthlySalary': monthlySalaryToSave,
        'hourlySalary': hourlySalaryToSave,
        'profileImage': profileImageBase64,
      }, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Profile updated successfully')),
      );
      Navigator.pop(context);
    } catch (e) {
      print('Error saving profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save profile')),
      );
    }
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

        aboutText = data['about'] ?? 'Enter about me...';
        selectedCare = List<String>.from(data['care_types'] ?? []);
        selectedLanguages = List<String>.from(data['languages'] ?? []);
        customLanguages = List<String>.from(data['customLanguages'] ?? []);
        selectedJobTypes = List<String>.from(data['jobTypes'] ?? []);
        _name = data['full_name'] ?? '';
        _location = data['location'] ?? '';
        _monthlySalary = (data['monthlySalary'] ?? 0).toDouble();
        _hourlySalary = (data['hourlySalary'] ?? 0).toDouble();
        print('Care: $selectedCare');


        if (selectedJobTypes.contains('Full Time')) {
          unavailableDates = List<String>.from(data['availabilityDates'] ?? [])
              .map((d) => DateTime.parse(d))
              .toList();
          selectedDates = {};
        } else {
          selectedDates = List<String>.from(data['availabilityDates'] ?? [])
              .map((d) => DateTime.parse(d))
              .toSet();
          unavailableDates = [];
        }
        if (profileImageBase64 != null && profileImageBase64.isNotEmpty) {
          try {
            _profileImage = base64Decode(profileImageBase64);
          } catch (e) {
            print('Error decoding base64 image: $e');
            _profileImage = null;
          }
        } else {
          _profileImage = null;
        }
      });
    } catch (e) {
      print('Failed to load user profile: $e');
    }
  }

  String encodeImageToBase64(Uint8List image) {
    return base64Encode(image);
  }
}