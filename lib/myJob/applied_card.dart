import 'package:flutter/material.dart';
import 'package:mobile_assignmt/theme/app_theme.dart';

class AppliedCard extends StatelessWidget {
  final String status, title, date, time, care, location, rate;

  const AppliedCard({super.key,
    required this.status,
    required this.title,
    required this.date,
    required this.time,
    required this.care,
    required this.location,
    required this.rate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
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
                    if (status == "ACCEPTED") ...[
                      Text('ACCEPTED', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                    ] else if (status == "REJECTED") ...[
                        Text('REJECTED', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    ] else if (status == "PENDING")...[
                      Text(status, style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                    ],
                  ],
                ),
                Row(
                  children: [
                    CircleAvatar(child: Icon(Icons.child_care_rounded)),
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
                    Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                  ],
                ),
                if (status == "PENDING") ...[
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton(
                        style: ButtonStyle(
                          backgroundColor: WidgetStateProperty.all(AppTheme.mainBtnColor),
                          foregroundColor: WidgetStateProperty.all(AppTheme.whiteColor),
                        ),
                        onPressed: () {
                          // Navigator.push(
                          //   context,
                          //   MaterialPageRoute<PaymentMethodPage>(
                          //     builder: (context) => const PaymentMethodPage(),
                          //   ),
                          // );
                        },
                        child: const Text("CANCEL"),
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
}
