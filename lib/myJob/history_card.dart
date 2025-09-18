import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HistoryCard extends StatefulWidget {
  final String startDate, jobDescription, category, type, city, state, appliedJob, rate, caregiver, caregiverLocation, caregiverAge, caregiverRating;

  const HistoryCard({
    super.key,
    required this.caregiver,
    required this.caregiverLocation,
    required this.caregiverAge,
    required this.caregiverRating,
    required this.appliedJob,
    required this.jobDescription,
    required this.startDate,
    required this.category,
    required this.type,
    required this.city,
    required this.state,
    required this.rate,
  });

  @override
  HistoryCardState createState() => HistoryCardState();
}

class HistoryCardState extends State<HistoryCard> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(radius: 30, child: Icon(Icons.person)), // Replace with actual image
                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.caregiver, style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('${widget.caregiverLocation}  | ${widget.caregiverAge} yrs old', style: TextStyle(color: AppTheme.greyFontColor)),
                    // Text(widget.caregiverRating, style: TextStyle(color: AppTheme.greyFontColor)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text("Amount to pay: RM ${widget.rate}", style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 12),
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
                  child: const Text("RATE"),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ExpansionTile(
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: EdgeInsets.all(5),
              title: Center(child: Text("View Job Details", style: TextStyle(fontSize: 13))),
              children: [
                const Text(
                  "Finding a Caregiver for Child Care",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.jobDescription,
                  textAlign: TextAlign.justify,
                ),
                infoRow("Job Category", widget.category),
                infoRow("Job Type", widget.type),
                infoRow("City", widget.city),
                infoRow("State", widget.state),
                infoRow("Start Date", widget.startDate),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(value, softWrap: true),
            ],
          ),

        ],
      ),
    );
  }
}
