import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../Theme/app_theme.dart';
import '../components/caregiverClass.dart';

class HireCaregiverPage extends StatefulWidget {
  final Caregiver caregiver;
  const HireCaregiverPage({super.key, required this.caregiver});

  @override
  _HireCaregiverPageState createState() => _HireCaregiverPageState();
}

class _HireCaregiverPageState extends State<HireCaregiverPage> {
  final TextEditingController workingLocationController = TextEditingController();
  final TextEditingController workingStartTimeController = TextEditingController();
  final TextEditingController workingEndTimeController = TextEditingController();
  final TextEditingController salaryController = TextEditingController();
  final TextEditingController ageOfChildrenController = TextEditingController();
  final TextEditingController petTypeController = TextEditingController();
  final TextEditingController jobScopeController = TextEditingController();

  String? selectedJobType;
  String? selectedCategory;
  String? selectedChildrenCount;
  String? selectedPetCount;
  DateTime? startDate;
  DateTime? endDate;

  final List<String> jobCategories = ['Child Care', 'Pet Care', 'Housekeeping'];
  final List<String> childrenCountOptions = ['1', '2', '3', '4+'];
  final List<String> petCountOptions = ['1', '2', '3', '4+'];

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();

    final caregiverCategories = widget.caregiver.jobCategory;
    if (caregiverCategories != null && caregiverCategories.isNotEmpty) {
      selectedCategory = caregiverCategories.first;
    } else {
      selectedCategory = jobCategories.first;
    }

    final caregiverJobTypes = widget.caregiver.jobTypes;
    if (caregiverJobTypes != null && caregiverJobTypes.isNotEmpty) {
      selectedJobType = caregiverJobTypes.first;
    }

    selectedChildrenCount = childrenCountOptions.first;
    selectedPetCount = petCountOptions.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
        title: Text(
            'Hire Caregiver', style: TextStyle(color: AppTheme.whiteColor)),
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 10),
              _buildLabel("Job Type"),
              _buildDropdown(widget.caregiver.jobTypes ?? [], selectedJobType!, (value) {
                setState(() {
                  selectedJobType = value;
                });
              }),
              SizedBox(height: 20),
              _buildLabel("Job Category"),
              _buildJobCategoryDropdown(
                widget.caregiver.jobCategory,
                selectedCategory!,
                    (value) {
                  setState(() {
                    selectedCategory = value;
                  });
                },
              ),

              SizedBox(height: 20),
              _buildLabel("Start Time (24-hour format)"),
              _buildTimeField("e.g: 13:00", workingStartTimeController),

              SizedBox(height: 20),
              _buildLabel("End Time (24-hour format)"),
              _buildTimeField("e.g: 17:00", workingEndTimeController),

              SizedBox(height: 20),
              _buildLabel("Working Location"),
              _buildTextField(
                  "Enter full address here", workingLocationController,
                  maxLines: 5),
              SizedBox(height: 20),
              _buildLabel("Job Start Date"),
              _outlinedDateButton(startDate, () => _selectDate(context, true)),
              SizedBox(height: 10),
              _buildLabel("Job End Date"),
              _outlinedDateButton(endDate, () => _selectDate(context, false)),
              SizedBox(height: 20),
              if (selectedJobType == "Part Time" || selectedJobType == "One Time") ...[
                _buildLabel("Hourly Salary (RM/hour)"),
                _buildNumericTextField("e.g: 25", salaryController),
              ] else if (selectedJobType == "Full Time") ...[
                _buildLabel("Monthly Salary (RM/month)"),
                _buildNumericTextField("e.g: 2500", salaryController),
              ],
              SizedBox(height: 20),
              if (selectedCategory == 'Child Care') ...[
                _buildLabel("Number of Children"),
                _buildDropdown(
                    childrenCountOptions, selectedChildrenCount!, (value) {
                  setState(() {
                    selectedChildrenCount = value;
                  });
                }),
                SizedBox(height: 20),
                _buildLabel("Age of Children"),
                _buildTextField(
                    "e.g: 6 Years Old; 3 Years Old", ageOfChildrenController),
              ] else
                if (selectedCategory == 'Pet Care') ...[
                  _buildLabel("Number of Pet(s)"),
                  _buildDropdown(petCountOptions, selectedPetCount!, (value) {
                    setState(() {
                      selectedPetCount = value;
                    });
                  }),
                  SizedBox(height: 20),
                  _buildLabel("Pet(s) Type"),
                  _buildTextField("e.g: Dog; Cat", petTypeController),
                ],
              SizedBox(height: 20),
              _buildLabel("Job Scope"),
              _buildTextField(
                  "Write job scope here", jobScopeController, maxLines: 5),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.mainBtnColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _onSendOffer,
                  child: Text("SEND OFFER",
                      style: TextStyle(color: AppTheme.whiteColor)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
    );
  }

  Widget _buildTextField(String hint, TextEditingController controller,
      {int maxLines = 1}) {
    return TextField(
      cursorColor: AppTheme.mainBtnColor,
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppTheme.whiteColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    );
  }

  Widget _buildNumericTextField(String hint, TextEditingController controller) {
    return TextField(
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppTheme.whiteColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ),
    );
  }

  Widget _buildDropdown(List<String> items, String selectedItem,
      ValueChanged<String?> onChanged) {
    return InputDecorator(
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade700),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade900),
        ),
        filled: true,
        fillColor: AppTheme.whiteColor,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: selectedItem,
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildJobCategoryDropdown(
      List<String>? caregiverJobCategories, String selectedItem, ValueChanged<String?> onChanged) {
    return InputDecorator(
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade700),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade900),
        ),
        filled: true,
        fillColor: AppTheme.whiteColor,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: selectedItem,
          items: caregiverJobCategories?.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Future<void> _selectTime(BuildContext context, TextEditingController controller) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      final formattedTime = picked.format(context); // This returns '1:00 PM'
      // Convert to 24-hour format if needed
      final time = TimeOfDay(hour: picked.hour, minute: picked.minute);
      final formatted24h = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      controller.text = formatted24h;
    }
  }

  Widget _buildTimeField(String hint, TextEditingController controller) {
    return GestureDetector(
      onTap: () => _selectTime(context, controller),
      child: AbsorbPointer(
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: AppTheme.whiteColor,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startDate = picked;
        } else {
          endDate = picked;
        }
      });
    }
  }

  Widget _outlinedDateButton(DateTime? date, VoidCallback onPressed) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide(color: Colors.grey.shade400),
        backgroundColor: AppTheme.whiteColor,
      ),
      onPressed: onPressed,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          date != null
              ? "${date.day}-${date.month}-${date.year}"
              : "Select Date",
          style: TextStyle(color: Colors.black87),
        ),
      ),
    );
  }

  Future<void> _onSendOffer() async {
    if (!_validateForm()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in all required fields.')),
      );
      return;
    }

    final offerSummary = {
      'Caregiver Email': widget.caregiver.email,
      'Caregiver Name': widget.caregiver.name,
      'Category': selectedCategory,
      'Start Time': workingStartTimeController.text,
      'End Time': workingEndTimeController.text,
      'Location': workingLocationController.text,
      'Job Start Date': startDate?.toIso8601String(),
      'Job End Date': endDate?.toIso8601String(),
      'Salary': salaryController.text,
      'Job Scope': jobScopeController.text,
      'status': 'OFFERED',
      'providerId' : _auth.currentUser!.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'JobType': selectedJobType,
      if (selectedCategory == 'Child Care') ...{
        'Children Count': selectedChildrenCount,
        'Age of Children': ageOfChildrenController.text,
      } else if (selectedCategory == 'Pet Care') ...{
        'Pet Count': selectedPetCount,
        'Pet Type': petTypeController.text,
      }
    };

    try {
      final offersCollection = FirebaseFirestore.instance.collection('offers');
      final docId = '${widget.caregiver.email}_${DateTime.now().millisecondsSinceEpoch}';

      await offersCollection.doc(docId).set(offerSummary, SetOptions(merge: true));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Offer sent successfully!')),
      );

      Navigator.pop(context);
    } catch (e) {
      print('Error sending offer: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send offer. Please try again.')),
      );
    }
  }


  bool _validateForm() {
    if (workingLocationController.text.isEmpty ||
        workingStartTimeController.text.isEmpty ||
        workingEndTimeController.text.isEmpty ||
        salaryController.text.isEmpty ||
        jobScopeController.text.isEmpty ||
        startDate == null ||
        endDate == null ||
        selectedCategory == null) {
      return false;
    }

    // Time validation
    final startParts = workingStartTimeController.text.split(':');
    final endParts = workingEndTimeController.text.split(':');

    if (startParts.length != 2 || endParts.length != 2) return false;

    final startHour = int.tryParse(startParts[0]);
    final startMinute = int.tryParse(startParts[1]);
    final endHour = int.tryParse(endParts[0]);
    final endMinute = int.tryParse(endParts[1]);

    if (startHour == null || startMinute == null || endHour == null || endMinute == null) return false;

    final startTime = TimeOfDay(hour: startHour, minute: startMinute);
    final endTime = TimeOfDay(hour: endHour, minute: endMinute);

    if (startTime.hour > endTime.hour ||
        (startTime.hour == endTime.hour && startTime.minute >= endTime.minute)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Start time must be before end time.')),
      );
      return false;
    }

    // One Time job type: start date must equal end date
    if (selectedJobType == "One Time") {
      if (startDate!.difference(endDate!).inDays != 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Start and end date must be the same for One Time job.')),
        );
        return false;
      }
    }

    if (selectedCategory == 'Child Care') {
      if (selectedChildrenCount == null || ageOfChildrenController.text.isEmpty) {
        return false;
      }
    }

    if (selectedCategory == 'Pet Care') {
      if (selectedPetCount == null || petTypeController.text.isEmpty) {
        return false;
      }
    }

    return true;
  }

  @override
  void dispose() {
    workingLocationController.dispose();
    salaryController.dispose();
    ageOfChildrenController.dispose();
    petTypeController.dispose();
    jobScopeController.dispose();
    super.dispose();
  }}
