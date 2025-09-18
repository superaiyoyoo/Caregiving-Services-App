import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/myCare/active_tab.dart';
import 'package:mobile_assignmt/services/job_service.dart';

import '../services/application_service.dart';
import 'applicant_card.dart';

class ApplicantTab extends StatelessWidget {
  final ApplicationService _applicationService = ApplicationService();

  ApplicantTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Application>>(
      stream: _applicationService.getApplicationsForProvider(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No applicants found'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final application = snapshot.data![index];
            final job = application.job;
            final applicant = application.applicant;

            final dateFormatDMY = DateFormat("dd/MM/yyyy");

            DateTime jobDate;
            if (job['date'] != null) {
              // jobDate = (jobData['date'] as Timestamp).toDate();
              jobDate = dateFormatDMY.tryParse(job['date']) ?? DateTime.now();
            } else {
              // Fallback if date is stored in another format
              jobDate = DateTime.now();
            }

            // Format the date
            final formattedDate = '${JobService.getDayOfWeek(jobDate)}, ${jobDate.day} ${JobService.getMonth(jobDate.month)} ${jobDate.year}';

            String rateInfo = '';
            if (job['rate'] != null) {
              rateInfo = job['rate'].toString();
            } else if (job['monthlySalary'] != null) {
              rateInfo = job['monthlySalary'].toString();
            } else if (job['hourlySalary'] != null) {
              rateInfo = job['hourlySalary'].toString();
            } else {
              rateInfo = '0';
            }

            return ApplicantCard(
              applicationId: application.id,
              caregiver: applicant['full_name'] ?? 'No name',
              caregiverLocation: applicant['location'] ?? 'No location',
              caregiverAge: _calculateAge(applicant['dateOfBirth']) ?? 'Age undefined',
              caregiverRating: applicant['rating'] != null
                  ? "${applicant['rating']} ★ (${applicant['reviewCount']} reviews)"
                  : "No rating",
              caregiverImage: applicant['profileImage'],
              appliedJob: job['title'] ?? 'No title',
              date: formattedDate,
              time: job['workingTime'] ?? 'No time',
              rate: rateInfo,
              onStatusChanged: (isAccepted) async {
                return await _applicationService.updateApplicationStatus(
                  applicationId: application.id,
                  jobId: application.jobRef.id,
                  status: isAccepted ? 'ACCEPTED' : 'REJECTED',
                );
              },
              category: job['category'] ?? 'No Category',
            );
          },
        );
      },
    );
  }

  String? _calculateAge(dynamic dateOfBirth) {
    if (dateOfBirth == null) return null;
    DateTime dob;

    if (dateOfBirth is Timestamp) {
      dob = dateOfBirth.toDate();
    } else if (dateOfBirth is String) {
      dob = DateTime.parse(dateOfBirth);
    } else {
      return null;
    }

    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return '$age';
  }
}
