import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_assignmt/myCare/job_card.dart';
import 'package:mobile_assignmt/services/job_service.dart';

import '../services/application_service.dart';
import 'applied_card.dart';

class AppliedTab extends StatelessWidget {
  final ApplicationService _applicationService = ApplicationService();

  AppliedTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppliedJob>>(
      stream: _applicationService.getAppliedJobsForSeeker(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No applications found'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.length,
          itemBuilder: (context, index) {
            final appliedJob = snapshot.data![index];
            final job = appliedJob.job;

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

            return JobCard(
              status: appliedJob.status,
              title: job['title'] ?? 'No title',
              date: formattedDate,
              time: job['workingTime'] ?? 'No time',
              care: job['children'] ?? 'No details',
              location: job['location'] ?? 'No location',
              rate: rateInfo,
              category: job['category'] ?? 'No category',
              timeType: job['timeType'] ?? 'No type',
            );
          },
        );
      },
    );
  }
}
