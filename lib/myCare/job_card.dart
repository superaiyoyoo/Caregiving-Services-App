import 'package:flutter/material.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

import '../functions/calculate_salary.dart';
import '../services/user_service.dart';

class JobCard extends StatelessWidget {
  final String status, title, date, time, care, location, rate, timeType, category;
  final String? caregiver, caregiverLocation, caregiverAge, caregiverRating, caregiverImage;
  final Function(bool)? onStatusChanged;

  const JobCard({super.key,
    required this.status,
    required this.title,
    required this.date,
    required this.time,
    required this.care,
    required this.location,
    required this.rate,
    required this.timeType,
    required this.category,
    this.caregiver = '',
    this.caregiverLocation = '',
    this.caregiverAge = '',
    this.caregiverRating = '',
    this.caregiverImage = '',
    this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {

    final String workingTime = time; // Get the working time from your widget
    final double hourlyRate = double.tryParse(rate) ?? 0.0; // Parse the rate as a double

    final double amountToPay = calculateAmountToPay(workingTime, hourlyRate);

    // final String jobStartDateString = startDate;
    // final String jobEndDateString = widget.state; //this is the job end date
    // final int numberOfDays = calculateNumberOfDays(jobStartDateString, jobEndDateString);
    //
    // final double total = amountToPay * numberOfDays;

    return Card(
      color: Colors.white,
      margin: EdgeInsets.only(bottom: 16),
      elevation: 3,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (status == "HIRED") ...[
                      Text('HIRED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ] else if (status == "PENDING")...[
                      Text(status, style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                    ] else if (status == "ACCEPTED") ...[
                      Text('ACCEPTED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ] else if (status == "REJECTED") ...[
                      Text('REJECTED', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ] else if (status == "ONGOING") ...[
                      Text('ONGOING', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    ] else if (status == "COMPLETED") ...[
                      Text('ACCEPTED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ] else if (status == "oCOMPLETED") ...[
                      Text('PENDING PAYMENT', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                    ] else if (status == "PAID") ...[
                      Text('ACCEPTED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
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
                    SizedBox(width: 8),
                    Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.event, size: 16),
                    SizedBox(width: 4),
                    Text(date),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.access_time_filled, size: 16),
                    SizedBox(width: 4),
                    Text(time),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.child_care, size: 16),
                    SizedBox(width: 4),
                    Text(care),
                  ],
                ),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16),
                    SizedBox(width: 4),
                    Text(location),
                  ],
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (status != "HISTORY") ...[
                      if (timeType == 'Full time') ...[
                        Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(' / Month', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                      ] else if (timeType == 'Part time') ...[
                        Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                      ] else ...[
                        Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                      ]
                    ] else ...[
                      // Text('Amount Paid: RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text("Amount paid: RM ${amountToPay.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold)),
                    ]
                  ],
                ),
                if (status == "HIRED") ...[
                  SizedBox(height: 12),
                  Divider(),
                  SizedBox(height: 12),
                  Text('Caregiver Hired:', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      caregiverImage != null
                      ? ClipOval(
                        child: SizedBox(
                          width: 50,
                          height: 50,
                          child: UserService.base64ToImage(caregiverImage),
                        ),
                      )
                      : const Icon(Icons.person, size: 40),
                      SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(caregiver!, style: TextStyle(fontWeight: FontWeight.bold)),
                          Text('$caregiverLocation | $caregiverAge yrs old', style: TextStyle(color: AppTheme.greyFontColor)),
                          // Text(caregiverRating!, style: TextStyle(color: AppTheme.greyFontColor)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Divider(),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.all(AppTheme.mainBtnColor),
                          foregroundColor: WidgetStateProperty.all(AppTheme.whiteColor),
                        ),
                        onPressed: () async {
                          final success = await onStatusChanged!(true);
                          if (success && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Successfully Marked as Completed')),
                            );
                          }
                        },
                        child: const Text("Mark as Completed"),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (status == "REJECTED") ...[
            SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12)),
                color: Colors.red,
              ),
              // color: Colors.red,
              child: Text(
                'APPLICATION REJECTED',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ]
        ],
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
