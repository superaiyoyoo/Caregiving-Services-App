import 'package:flutter/material.dart';
import 'package:mobile_assignmt/Profile/jobRelatedInfo.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

import '../Profile/jobSeekerProfile.dart';
import '../Screens/find_job_screen.dart';
import '../home/job_seeker_home.dart';
import '../myJob/my_job_screen.dart';

class SeekerBottomNavBar extends StatelessWidget {

  final int index;

  const SeekerBottomNavBar({super.key,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: ''),
        BottomNavigationBarItem(icon: Icon(Icons.search), label: ''),
        BottomNavigationBarItem(icon: Icon(Icons.work), label: ''),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
      ],
      type: BottomNavigationBarType.fixed,
      currentIndex: index,
      onTap: (index) {
        if (index == 0) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const JobSeekerHome()),
          );
        } else if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const FindJobScreen()),
          );
        } else if (index == 2) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MyJobScreen()),
          );
        } else if (index == 3) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProfileScreen()),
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
