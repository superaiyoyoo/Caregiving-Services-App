import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/myCare/to_pay_card.dart';
import 'package:mobile_assignmt/services/application_service.dart';
import 'job_card.dart';

class ToPayTab extends StatefulWidget {
  const ToPayTab({super.key});

  @override
  State<ToPayTab> createState() => _ToPayTabState();
}

class _ToPayTabState extends State<ToPayTab> {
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
          .where('status', isEqualTo: 'COMPLETED')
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
            child: Text('No pending payments found'),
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
            final caregiverRef = jobDatas['applicantRef'] as DocumentReference;

            return FutureBuilder<DocumentSnapshot>(
              future: caregiverRef.get(), // Fetch the caregiver document
              builder: (context, caregiverSnapshot) {
                // Default values if caregiver data isn't available
                String caregiverName = '';
                String caregiverLocation = '';
                String caregiverAge = '';
                String? caregiverRating;
                String? caregiverImage;

                if (caregiverSnapshot.hasData && caregiverSnapshot.data?.exists == true) {
                  final caregiverData = caregiverSnapshot.data!.data() as Map<String, dynamic>?;
                  final dob = _parseDateOfBirth(caregiverData?['dateOfBirth']);

                  caregiverName = caregiverData?['full_name'];
                  caregiverLocation = caregiverData?['location'];
                  caregiverAge = _calculateAge(dob).toString();
                  if (caregiverData?['rating'] != null) {
                    caregiverRating =
                    "${caregiverData?['rating']} ★ (${caregiverData?['reviewCount'] ??
                        0} reviews)";
                  }
                  caregiverImage = caregiverData?['profileImage'];
                }

                final dateFormatDMY = DateFormat("dd/MM/yyyy");

                DateTime jobDate;
                if (jobData['date'] != null) {
                  // jobDate = (jobData['date'] as Timestamp).toDate();
                  jobDate = dateFormatDMY.tryParse(jobData['date']) ?? DateTime.now();
                } else if (jobData['Job Start Date'] != null) {
                  jobDate = DateTime.tryParse(jobData['Job Start Date']) ?? DateTime.now();
                } else {
                  // Fallback if date is stored in another format
                  jobDate = DateTime.now();
                }

                final date = jobData['date'];
                print('JobDate: $jobDate, $date');

                // if (jobData['Job End Date'] != null) {
                //   jobDateEnd = DateTime.tryParse(jobData['Job End Date']) ?? DateTime.now();
                //   final formattedEndDate = '${_getDayOfWeek(jobDateEnd)}, ${jobDateEnd.day} ${_getMonth(jobDateEnd.month)} ${jobDateEnd.year}';
                // }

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

                final location = jobData['location'] ?? jobData['Location'] ?? 'No Location';
                // final parts = location.split(',').map((e) => e.trim()).toList();
                // final city = parts[0];
                // final state = parts[1];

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

                final jobRef = jobDatas['jobRef'] as DocumentReference;

                return ToPayCard(
                  status: jobDatas['status'] ?? 'PENDING',
                  appliedJob: jobData['title'] ?? jobData['Job Scope'] ?? 'No Title',
                  category: jobData['category'] ?? jobData['Category'] ?? 'No Category',
                  startDate: formattedDate,
                  // startDate: jobData['date'] ?? jobData['Job Start Date'] ?? 'No Start Date',
                  jobDescription: jobData['description'] ?? jobData['Job Scope'] ?? 'No Description',
                  city: location ?? 'No City',
                  state: jobData['date'] ?? jobData['Job End Date'] ?? 'No State', //assume this as the job end date
                  type: jobData['timeType'] ?? jobData['JobType'] ?? 'No Type Specified',
                  time: jobData['workingTime'] ?? '$formattedStartTime - $formattedEndTime' ?? 'No Time',
                  rate: rateInfo,
                  caregiver: caregiverName,
                  caregiverLocation: caregiverLocation,
                  caregiverAge: caregiverAge,
                  caregiverRating: caregiverRating ?? 'No Rating',
                  caregiverImage: caregiverImage,
                  jobId: jobRef.id,
                  providerId: currentUser.uid,
                  seekerId: caregiverRef.id,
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