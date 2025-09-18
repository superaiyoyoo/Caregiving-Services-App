import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/services/application_service.dart';
import 'job_card.dart';

class ActiveTab extends StatefulWidget {
  const ActiveTab({super.key});

  @override
  State<ActiveTab> createState() => _ActiveTabState();
}

class _ActiveTabState extends State<ActiveTab> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      return const Center(
        child: Text('You need to be logged in to view active jobs'),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('users').doc(currentUser.uid).collection('hiredJobs')
          .where('status', isEqualTo: 'HIRED')
          .orderBy('hiredAt', descending: true)
          .snapshots(),

      builder: (context, snapshot) {
        // Handle loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Handle error state
        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}'),
          );
        }

        // Handle empty state
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No active jobs found'),
          );
        }

        // Process and display the data
        final jobs = snapshot.data!.docs;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: jobs.length,
          itemBuilder: (context, index) {
            final jobDatas = jobs[index].data() as Map<String, dynamic>;
            final jobData = jobDatas['jobData'] as Map<String, dynamic>;

            // Check if caregiver is a DocumentReference
            final caregiverRef = jobDatas['applicantRef'] as DocumentReference?;

            return FutureBuilder<DocumentSnapshot>(
              future: caregiverRef?.get(), // Fetch the caregiver document
              builder: (context, caregiverSnapshot) {
                // Default values if caregiver data isn't available
                String? caregiverName;
                String? caregiverLocation;
                String? caregiverAge;
                String? caregiverRating;
                String? caregiverImage;

                if (caregiverSnapshot.hasData && caregiverSnapshot.data?.exists == true) {
                  final caregiverData = caregiverSnapshot.data!.data() as Map<String, dynamic>?;
                  final dob = _parseDateOfBirth(caregiverData?['dateOfBirth']);

                  caregiverName = caregiverData?['full_name'];
                  caregiverLocation = caregiverData?['location'];
                  caregiverAge = _calculateAge(dob)?.toString();
                  if (caregiverData?['rating'] != null) {
                    caregiverRating =
                    "${caregiverData?['rating']} ★ (${caregiverData?['reviewCount'] ??
                        0} reviews)";
                  }
                  caregiverImage = caregiverData?['profileImage'];
                }

                // // Convert Firestore timestamp to DateTime if needed
                DateTime jobDate;
                if (jobData['date'] is Timestamp) {
                  jobDate = (jobData['date'] as Timestamp).toDate();
                } else if (jobData['Job Start Date'] != null) {
                  jobDate = DateTime.tryParse(jobData['Job Start Date']) ?? DateTime.now();
                } else {
                  // Fallback if date is stored in another format
                  jobDate = DateTime.now();
                }

                // Format the date
                final formattedDate = '${_getDayOfWeek(jobDate)}, ${jobDate.day} ${_getMonth(jobDate.month)} ${jobDate.year}';

                String rateInfo = '';
                if (jobData['rate'] != null) {
                  rateInfo = jobData['rate'].toString();
                } else if (jobData['monthlySalary'] != null) {
                  rateInfo = jobData['monthlySalary'].toString();
                } else if (jobData['hourlySalary'] != null) {
                  rateInfo = jobData['hourlySalary'].toString();
                } else if (jobData['Salary'] != null) {
                  rateInfo = jobData['Salary'].toString();
                } else {
                  rateInfo = '0';
                }

                final startTime = jobData['Start Time'];
                final endTime = jobData['End Time'];

                String formattedStartTime = 'N/A';
                String formattedEndTime = 'N/A';

                try {
                  // Assuming the times are in 24-hour format like "18:00"
                  final inputFormat = DateFormat('HH:mm');
                  final outputFormat = DateFormat('h:mm a'); // Format for 12-hour with AM/PM

                  if (startTime != null) {
                    final startDateTime = inputFormat.parse(startTime);
                    formattedStartTime = outputFormat.format(startDateTime);
                  }

                  if (endTime != null) {
                    final endDateTime = inputFormat.parse(endTime);
                    formattedEndTime = outputFormat.format(endDateTime);
                  }
                } catch (e) {
                  // Handle potential parsing errors
                  print('Error formatting time: $e');
                  // formattedStartTime and formattedEndTime will remain 'N/A'
                }

                final category = jobData['Category'] ?? jobData['category']; // Get category from jobData or job
                String careDetails = 'No details';

                if (category == 'Child Care') {
                  final childrenCount = jobData['Children Count'];
                  final ageOfChildren = jobData['Age of Children'];
                  if (childrenCount != null || ageOfChildren != null) {
                    careDetails = '';
                    if (childrenCount != null) {
                      careDetails += '$childrenCount children';
                    }
                    if (childrenCount != null && ageOfChildren != null) {
                      careDetails += ', ';
                    }
                    if (ageOfChildren != null) {
                      careDetails += 'aged $ageOfChildren';
                    }
                  }
                } else if (category == 'Pet Care') {
                  final petCount = jobData['Pet Count'];
                  final petType = jobData['Pet Type'];
                  if (petCount != null || petType != null) {
                    careDetails = '';
                    if (petCount != null) {
                      careDetails += '$petCount pet(s)';
                    }
                    if (petCount != null && petType != null) {
                      careDetails += ', ';
                    }
                    if (petType != null) {
                      careDetails += petType;
                    }
                  }
                } else if (category == 'Housekeeping') {
                  careDetails = jobData['Job Scope'] ?? 'No details';
                }

                return JobCard(
                  status: jobDatas['status'] ?? 'PENDING',
                  title: jobData['title'] ?? jobData['Job Scope'] ?? 'No Title',
                  category: jobData['category'] ?? jobData['Category'] ?? 'No Category',
                  date: formattedDate,
                  time: jobData['workingTime'] ?? '$formattedStartTime - $formattedEndTime' ?? 'No Time Specified',
                  // jobType: jobData['timeType'] ?? 'No Time Specified',
                  care: jobData['children'] ?? careDetails ?? 'No Care Details',
                  location: jobData['location'] ?? jobData['Location'] ?? 'No Location',
                  timeType: jobData['timeType'] ?? 'No Type Specified',
                  rate: rateInfo,
                  // Optional caregiver details - may not be present for PENDING jobs
                  caregiver: caregiverName ?? 'No Name',
                  caregiverLocation: caregiverLocation,
                  caregiverAge: caregiverAge,
                  caregiverRating: caregiverRating ?? 'No Rating',
                  caregiverImage: caregiverImage,
                  onStatusChanged: (bool isHired) async {
                    final jobRefValue = jobDatas['jobRef'] ?? jobData['jobRef'];
                    final jobRef = jobRefValue as DocumentReference;
                    return await ApplicationService().updateHiredJobStatus(jobRef.id, currentUser.uid, caregiverRef!.id);
                  }
                );
              },
            );
          },
        );
      },
    );
  }

  // Helper methods for date formatting
  String _getDayOfWeek(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  String _getMonth(int month) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  DateTime? _parseDateOfBirth(dynamic dob) {
    if (dob == null) return null;

    if (dob is Timestamp) {
      return dob.toDate();
    } else if (dob is String) {
      return DateTime.tryParse(dob);
    }
    return null;
  }

  int? _calculateAge(DateTime? dateOfBirth) {
    if (dateOfBirth == null) return null;

    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;

    // Adjust if birthday hasn't occurred yet this year
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }

    return age;
  }
}