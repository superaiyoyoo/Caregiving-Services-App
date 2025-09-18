import 'package:flutter/material.dart';

import '../services/user_service.dart';
import '../theme/app_theme.dart';

class ApplicantCard extends StatelessWidget {
  final String date, time, appliedJob, rate, caregiver, caregiverLocation, caregiverAge, caregiverRating;
  final String applicationId, category;
  final String? caregiverImage;
  final Function(bool) onStatusChanged;

  const ApplicantCard({super.key,
    required this.caregiver,
    required this.caregiverLocation,
    required this.caregiverAge,
    required this.caregiverRating,
    required this.appliedJob,
    required this.date,
    required this.time,
    required this.rate,
    required this.applicationId,
    required this.onStatusChanged,
    this.caregiverImage,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                caregiverImage != null
                    ? ClipOval(
                  child: SizedBox(
                    width: 70,
                    height: 70,
                    child: UserService.base64ToImage(caregiverImage),
                  ),
                )
                    : const CircleAvatar(radius: 30, child: Icon(Icons.person, size: 35)),

                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(caregiver, style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('$caregiverLocation | $caregiverAge yrs old', style: TextStyle(color: AppTheme.greyFontColor)),
                    // Text(caregiverRating, style: TextStyle(color: AppTheme.greyFontColor)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12),
            Divider(),
            SizedBox(height: 12),
            Text('Applying for:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: _getCategoryBgColor(),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Center(
                    child: _getCategoryIcon(),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(appliedJob, style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('$date | $time', style: TextStyle(color: AppTheme.subFontColor)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: OutlinedButton(
                      onPressed: () async {
                        final success = await onStatusChanged(false);
                        if (success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Application rejected')),
                          );
                          // Optionally remove the card immediately
                          // You can use a state management solution here
                        }
                      },
                      child: const Text("REJECT")
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ButtonStyle(
                        backgroundColor: WidgetStateProperty.all(AppTheme.mainBtnColor),
                        foregroundColor: WidgetStateProperty.all(AppTheme.whiteColor)
                    ),
                    onPressed: () async {
                      final success = await onStatusChanged(true);
                      if (success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Application accepted')),
                        );
                      }
                    },
                    child: const Text("HIRE"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getCategoryBgColor() {
    switch (category.toLowerCase()) {
      case 'childcare':
      case 'child care':
        return const Color(0xFFFFF3E0);
      case 'pet care':
        return const Color(0xFFE5F2FE);
      case 'housekeeping':
        return const Color(0xFFF1F8E9);
      default:
        return const Color(0xFFFFF1E6);
    }
  }

  Widget _getCategoryIcon() {
    IconData iconData;
    Color iconColor;
    Color bgColor;

    switch (category.toLowerCase()) {
      case 'childcare':
      case 'child care':
        iconData = Icons.child_care;
        iconColor = Colors.red;
        bgColor = const Color(0xFFFFF3E0);
        break;
      case 'pet care':
        iconData = Icons.pets;
        iconColor = Colors.blue;
        bgColor = const Color(0xFFE5F2FE);
        break;
      case 'housekeeping':
        iconData = Icons.cleaning_services;
        iconColor = Colors.green;
        bgColor = const Color(0xFFF1F8E9);
        break;
      default:
        iconData = Icons.work;
        iconColor = Colors.orange;
        bgColor = const Color(0xFFFFF1E6);
    }

    return CircleAvatar(backgroundColor: bgColor, child: Icon(iconData, color: iconColor, size: 24));
  }
}
