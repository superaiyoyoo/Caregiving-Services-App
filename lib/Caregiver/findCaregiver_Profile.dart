import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:mobile_assignmt/Theme/app_theme.dart';
import 'package:mobile_assignmt/Caregiver/hireCaregiver.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../home/findCaregiver.dart';
import '../components/caregiverClass.dart';

class CaregiverProfilePage extends StatefulWidget {
  final Caregiver caregiver;
  const CaregiverProfilePage({super.key, required this.caregiver});

  @override
  State<CaregiverProfilePage> createState() => _CaregiverProfilePageState();
}

class _CaregiverProfilePageState extends State<CaregiverProfilePage> {
  final DateTime _today = DateTime.now();
  late List<dynamic> availableDates;


  @override
  void initState() {
    super.initState();

    print('Raw image string: ${widget.caregiver.profileImage}');
    // Parse available dates
    availableDates = widget.caregiver.availableDates!
        .map((dateString) => _onlyDate(DateTime.parse(dateString)))
        .toList();
  }

  DateTime _onlyDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  bool _isAvailable(DateTime day) {
    final normalizedDay = _onlyDate(day);
    return availableDates.any((d) => _onlyDate(d).isAtSameMomentAs(normalizedDay));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.mainBtnColor,
        leading: BackButton(color: AppTheme.whiteColor),
        elevation: 0,
      ),
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Profile Section
              _buildProfileSection(),

              const SizedBox(height: 16),
              _infoCard(
                title: 'Personal Information',
                children: [
                  _infoRow('Age', '${widget.caregiver.age} Years Old'),
                  _infoRow('Gender', '${widget.caregiver.gender}'),
                  _infoRow('Education', '${widget.caregiver.education}'),
                  _infoRow('Language', ''),
                  if (widget.caregiver.languages != null && widget.caregiver.languages!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 4.0),
                      child: Row(
                        children: widget.caregiver.languages!.map((lang) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: _languageTag(lang),
                          );
                        }).toList(),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _infoCard(
                title: 'Job Information',
                children: [
                  _infoRow('Preferred Location', '${widget.caregiver.location}'),
                  _infoRow('Preferred Salary', 'Monthly: \$${widget.caregiver.monthlySalary}/ Hourly: \$${widget.caregiver.hourlySalary}'),
                  _infoRow('Job Category', '${widget.caregiver.jobCategory?.join(', ')}'),
                  _infoRow('Job Type', '${widget.caregiver.jobTypes?.join(', ')}'),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
                    child: Text(
                      'Availability ( ● = ${widget.caregiver.jobTypes?.any((type) => type.toLowerCase() == 'full time') == true ? 'Unavailable' : 'Available'} )',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                  ),

                  const SizedBox(height: 10),
                  TableCalendar(
                    firstDay: _today,
                    lastDay: _today.add(const Duration(days: 365)),
                    focusedDay: _today,
                    calendarFormat: CalendarFormat.month,
                    availableGestures: AvailableGestures.all,
                    headerStyle: HeaderStyle(
                      formatButtonVisible: false,
                      titleCentered: true,
                      titleTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      leftChevronIcon: Icon(Icons.chevron_left, color: AppTheme.whiteColor),
                      rightChevronIcon: Icon(Icons.chevron_right, color: AppTheme.whiteColor),
                      decoration: BoxDecoration(
                        color: AppTheme.mainBtnColor,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                      ),
                    ),
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, focusedDay) {
                        if (_isAvailable(day)) {
                          return Center(
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.grey[400], // Grey out available dates
                              ),
                              padding: const EdgeInsets.all(10),
                              child: Text('${day.day}', style: TextStyle(color: AppTheme.whiteColor)),
                            ),
                          );
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => HireCaregiverPage(caregiver: widget.caregiver)));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1C0477),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 16),
                ),
                child: Text('HIRE NOW', style: TextStyle(fontSize: 16, color: AppTheme.whiteColor)),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.mainBtnColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundImage: widget.caregiver.profileImage != null
                        ? MemoryImage(widget.caregiver.profileImage!)
                        : const AssetImage('assets/images/defaultProfile.png') as ImageProvider,
                  ),
                  const Positioned(
                    bottom: 4,
                    right: 4,
                    child: Icon(
                      Icons.verified,
                      color: Colors.green,
                      size: 30,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 20), // spacing between avatar and text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 15),
                    Text(
                      widget.caregiver.name ?? 'Caregiver',
                      style: TextStyle(color: AppTheme.whiteColor, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 20),
                    Text(
                        'About Me: ${widget.caregiver.about ?? ""}',
                        style: TextStyle(color: AppTheme.greyFontColor, fontSize: 12, fontStyle: FontStyle.italic)
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _infoCard({required String title, required List<Widget> children}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: AppTheme.whiteColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.blackColor.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _languageTag(String language) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(language, style: const TextStyle(fontSize: 14)),
    );
  }
}