import 'package:flutter/material.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

import '../components/provider_bottom_nav_bar.dart';
import 'to_pay_tab.dart';
import 'active_tab.dart';
import 'applicant_tab.dart';
import 'history_tab.dart';

class MyCareScreen extends StatefulWidget {
  const MyCareScreen({super.key});

  @override
  MyCareScreenState createState() => MyCareScreenState();
}

class MyCareScreenState extends State<MyCareScreen> with SingleTickerProviderStateMixin {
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
        title: Text('My Care', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          indicatorColor: AppTheme.orangeColor,
          labelColor: AppTheme.orangeColor,
          unselectedLabelColor: AppTheme.mainFontColor,
          dividerColor: Colors.transparent,
          labelPadding: const EdgeInsets.symmetric(horizontal: 0),
          tabs: [
            Tab(text: 'Active'),
            Tab(text: 'Applicant'),
            Tab(text: 'To Pay'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ActiveTab(),
          ApplicantTab(),
          ToPayTab(),
          HistoryTab(),
        ],
      ),
      bottomNavigationBar: ProviderBottomNavBar(index: 3),
    );
  }
}
