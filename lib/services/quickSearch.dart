import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../Theme/app_theme.dart';
import '../components/caregiverClass.dart';
import '../components/caregiver_card.dart';
import '../Caregiver/findCaregiver_Profile.dart';

class CaregiversListPage extends StatelessWidget {
  final List<Caregiver> caregiver;
  final String jobCategory;

  const CaregiversListPage(
      {super.key, required this.caregiver, required this.jobCategory});

  @override
  Widget build(BuildContext context) {
    // Filter caregivers based on the selected job category
    final List caregivers = filterCaregivers(caregiver, jobCategory);

    return Scaffold(
      appBar: AppBar(
        title: Text('$jobCategory Caregivers', style: TextStyle(color: AppTheme.whiteColor)),
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
      ),
      body: ListView.separated(
        padding: EdgeInsets.all(15),
        itemCount: caregivers.length,
        separatorBuilder: (context, index) => const SizedBox(height: 15),
        itemBuilder: (context, index) {
          final caregiver = caregivers[index];
          return CaregiverCard(
            name: caregiver.name ?? 'No Name',
            location: caregiver.location ?? 'Location not specified',
            age: caregiver.age ?? 0,
            jobCategory: caregiver.jobCategory ?? ['Not specified'],
            jobType: caregiver.jobTypes ?? ['Not specified'],
            salary: caregiver.getSalary(),
            about: caregiver.about ?? 'No description',
            imageUrl: caregiver.profileImage,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CaregiverProfilePage(caregiver: caregiver),
                ),
              );
            },
          );
        },
      ),
    );

  }

  // Sample function to filter caregivers by job category (use your actual data source here)
  static List<Caregiver> filterCaregivers(List<Caregiver> caregivers, String jobCategory) {
    final categoryToMatch = jobCategory.toLowerCase();

    return caregivers.where((caregiver) {
      final itemCategories = caregiver.jobCategory
          ?.map((e) => e.toLowerCase())
          .toList() ?? [];

      return itemCategories.any((c) => c.contains(categoryToMatch));
    }).toList();
  }
}