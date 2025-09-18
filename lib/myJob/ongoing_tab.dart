import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/myCare/job_card.dart';
import 'package:mobile_assignmt/services/job_service.dart';

class OngoingTab extends StatelessWidget {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  OngoingTab({super.key});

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
          .collection('users')
          .doc(currentUser.uid)
          .collection('appliedJobs')
          .where('status', whereIn: ['ACCEPTED', 'COMPLETED'])
          .snapshots(),

      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No ongoing jobs found'),
          );
        }

        final jobs = snapshot.data!.docs;

        print('Fetched ${jobs.length} ongoing jobs');

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: jobs.length,
          itemBuilder: (context, index) {
            // final appliedJob = snapshot.data![index];
            final job = jobs[index].data() as Map<String, dynamic>;
            final jobRef = job['jobRef'] as DocumentReference?;
            final jobData = job['job'] as Map<String, dynamic>?;
            final status = job['status'] as String;

            if (jobRef != null) {
              return FutureBuilder<DocumentSnapshot>(
                  future: jobRef.get(),
                  // This returns a Future<DocumentSnapshot>
                  builder: (context, jobSnapshot) {
                    if (jobSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      // Show a loading indicator for each job item while fetching
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }

                    if (jobSnapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(
                            child: Text(
                                'Error loading job details: ${jobSnapshot
                                    .error}')),
                      );
                    }

                    if (!jobSnapshot.hasData || !jobSnapshot.data!.exists) {
                      // Handle cases where the job document doesn't exist
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(child: Text('Job details not found')),
                      );
                    }

                    final job = jobSnapshot.data!.data() as Map<String,
                        dynamic>?;

                    print('Fetched job data: $job');

                    if (job == null) {
                      // Handle cases where job data is null
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: Center(child: Text('Job data is null')),
                      );
                    }

                    print('Job Data: $job');

                    final dateFormatDMY = DateFormat("dd/MM/yyyy");

                    DateTime jobDate;
                    if (job['date'] != null) {
                      // jobDate = (jobData['date'] as Timestamp).toDate();
                      jobDate = dateFormatDMY.tryParse(job['date']) ?? DateTime.now();
                    } else if (jobData?['Job Start Date'] != null) {
                      jobDate = DateTime.tryParse(jobData?['Job Start Date']) ?? DateTime.now();
                    } else {
                      // Fallback if date is stored in another format
                      jobDate = DateTime.now();
                    }

                    final formattedDate =
                        '${JobService.getDayOfWeek(jobDate)}, ${jobDate
                        .day} ${JobService.getMonth(jobDate.month)} ${jobDate
                        .year}';

                    // Flexible salary extraction
                    String rateInfo = job['rate']?.toString() ??
                        job['monthlySalary']?.toString() ??
                        job['hourlySalary']?.toString() ??
                        jobData?['Salary']?.toString() ??
                        '0';


                    String jobStatus = (jobData?['Status'] ?? status == 'COMPLETED')
                        ? 'oCOMPLETED'
                        : 'ONGOING';


                    return JobCard(
                      status: jobStatus,
                      // status: job['status'] ?? 'ONGOING',
                      title: job['title'] ?? jobData?['Job Scope'] ?? 'No title',
                      date: formattedDate,
                      time: job['workingTime'] ?? jobData?['Start Time'] ?? 'No time',
                      care: job['children'] ?? jobData?['Age of Children'] ?? 'No details',
                      location: job['location'] ?? jobData?['Location'] ?? 'No location',
                      rate: rateInfo,
                      category: job['category'] ?? jobData?['Category'] ?? 'No category',
                      timeType: job['timeType'] ??
                          (jobData?['JobType'] is List
                              ? (jobData?['JobType'] as List).join(', ')
                              : jobData?['JobType'] ?? 'No type'),
                    );
                  }
              );
            } else {
              DateTime jobDate;
              if (job['date'] is Timestamp) {
                jobDate = (job['date'] as Timestamp).toDate();
              } else if (jobData?['Job Start Date'] != null) {
                jobDate = DateTime.tryParse(jobData?['Job Start Date']) ??
                    DateTime.now();
              } else {
                jobDate = DateTime.now();
              }

              final formattedDate =
                  '${JobService.getDayOfWeek(jobDate)}, ${jobDate
                  .day} ${JobService.getMonth(jobDate.month)} ${jobDate
                  .year}';

              // Flexible salary extraction
              String rateInfo = job['rate']?.toString() ??
                  job['monthlySalary']?.toString() ??
                  job['hourlySalary']?.toString() ??
                  jobData?['Salary']?.toString() ??
                  '0';

              String jobStatus = (jobData?['Status'] ?? job['status'] == 'COMPLETED')
                  ? 'oCOMPLETED'
                  : 'ONGOING';

              final startTime = jobData?['Start Time'];
              final endTime = jobData?['End Time'];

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

              final category = jobData?['Category'] ?? job['category']; // Get category from jobData or job
              String careDetails = 'No details';

              if (category == 'Child Care') {
                final childrenCount = jobData?['Children Count'];
                final ageOfChildren = jobData?['Age of Children'];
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
                final petCount = jobData?['Pet Count'];
                final petType = jobData?['Pet Type'];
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
                careDetails = jobData?['Job Scope'];
              }

              return JobCard(
                status: jobStatus,
                title: job['title'] ?? jobData?['Job Scope'] ?? 'No title',
                date: formattedDate,
                time: job['workingTime'] ?? '$formattedStartTime - $formattedEndTime' ?? 'No time',
                care: job['children'] ?? careDetails ?? 'No details',
                location: job['location'] ?? jobData?['Location'] ?? 'No location',
                rate: rateInfo,
                category: job['category'] ?? jobData?['Category'] ?? 'No category',
                timeType: job['timeType'] ??
                    (jobData?['JobType'] is List
                        ? (jobData?['JobType'] as List).join(', ')
                        : jobData?['JobType'] ?? 'No type'),
              );
            }
          }
        );
      },
    );
  }
}
