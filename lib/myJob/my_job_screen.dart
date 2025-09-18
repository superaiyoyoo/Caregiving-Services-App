import 'package:flutter/material.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

import 'package:mobile_assignmt/components/seeker_bottom_nav_bar.dart';
import 'applied_tab.dart';
import 'history_tab.dart';
import 'offered_tab.dart';
import 'ongoing_tab.dart';

class MyJobScreen extends StatefulWidget {
  const MyJobScreen({super.key});

  @override
  MyJobScreenState createState() => MyJobScreenState();
}

class MyJobScreenState extends State<MyJobScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('My Jobs', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorColor: AppTheme.orangeColor,
          labelColor: AppTheme.orangeColor,
          unselectedLabelColor: AppTheme.mainFontColor,
          dividerColor: Colors.transparent,
          tabs: [
            Tab(text: 'Applied'),
            Tab(text: 'Offered'),
            Tab(text: 'Ongoing'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          AppliedTab(),
          OfferedTab(),
          OngoingTab(),
          HistoryTab(),
        ],
      ),
      bottomNavigationBar: SeekerBottomNavBar(index: 2),
    );
  }
}
