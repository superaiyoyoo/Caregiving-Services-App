import 'package:flutter/material.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

import '../Screens/find_job_screen.dart';
import '../Screens/post_job_screen.dart';
import '../home/findCaregiver.dart';
import '../home/job_provider_home.dart';
import '../myCare/my_care_screen.dart';
import '../Screens/job_provider_profile_screen.dart';

class ProviderBottomNavBar extends StatelessWidget {

  final int index;

  const ProviderBottomNavBar({super.key,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: [
        const BottomNavigationBarItem(icon: Icon(Icons.home), label: ''),
        const BottomNavigationBarItem(icon: Icon(Icons.search), label: ''),
        BottomNavigationBarItem(icon: Icon(Icons.add_circle, size: 35, color: AppTheme.mainBtnColor), label: ''),
        const BottomNavigationBarItem(icon: Icon(Icons.work), label: ''),
        const BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
      ],
      type: BottomNavigationBarType.fixed,
      currentIndex: index,
      onTap: (index) {
        if (index == 0) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const JobProviderHome()),
          );
        } else if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FindCaregiverScreen()),
          );
        } else if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const PostJobScreen()),
          );
        } else if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MyCareScreen()),
          );
        } else if (index == 4) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const JobProviderProfileScreen()),
          );
        }
      },
      selectedItemColor: AppTheme.orangeColor,
      unselectedItemColor: Colors.grey,
      showSelectedLabels: false,
      showUnselectedLabels: false,
    );
  }
}
