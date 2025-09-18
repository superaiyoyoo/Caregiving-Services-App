import 'package:flutter/material.dart';
import 'package:mobile_assignmt/functions/calculate_salary.dart';
import 'package:mobile_assignmt/myCare/payment_method.dart';

import '../Screens/rating_screen.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';

class ToPayCard extends StatefulWidget {
  final String status, startDate, jobDescription, category, type, city, state, appliedJob, rate, caregiver, caregiverLocation, caregiverAge, caregiverRating;
  final String? caregiverImage;
  final String jobId, providerId, seekerId, time;

  const ToPayCard({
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
    this.caregiverImage,
    required this.status,
    required this.jobId,
    required this.providerId,
    required this.seekerId,
    required this.time,
  });

  @override
  ToPayCardState createState() => ToPayCardState();
}

class ToPayCardState extends State<ToPayCard> {
  bool expanded = false;
  bool hasRated = false;
  double userRating = 0.0;

  @override
  Widget build(BuildContext context) {
    final String workingTime = widget.time; // Get the working time from your widget
    final double hourlyRate = double.tryParse(widget.rate) ?? 0.0; // Parse the rate as a double

    final double amountToPay = calculateAmountToPay(workingTime, hourlyRate);

    final String jobStartDateString = widget.startDate;
    final String jobEndDateString = widget.state; //this is the job end date
    final int numberOfDays = calculateNumberOfDays(jobStartDateString, jobEndDateString);

    print('Number of days: $numberOfDays');
    print(widget.rate);
    print(widget.type);

    final double total = amountToPay * numberOfDays;

    return Card(
      color: AppTheme.whiteColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                widget.caregiverImage != null
                    ? ClipOval(
                  child: SizedBox(
                    width: 70,
                    height: 70,
                    child: UserService.base64ToImage(widget.caregiverImage),
                  ),
                )
                    : const Icon(Icons.person, size: 40),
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
            if (widget.status == 'COMPLETED')...[
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.type == 'Full time' || widget.type == 'Full Time') ... [
                    Text("Amount to pay: RM ${widget.rate}", style: TextStyle(fontWeight: FontWeight.bold)),
                  ] else ... [
                    Text("Amount to pay: RM ${total.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold)),
                  ]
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
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PaymentMethodPage(
                              jobId: widget.jobId,
                              providerId: widget.providerId,
                              seekerId: widget.seekerId
                          ),
                        ),
                      );
                    },
                    child: const Text("PAY"),
                  ),
                ],
              ),
            ] else if (widget.status == 'PAID')...[
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.type == 'Full time' || widget.type == 'Full Time') ... [
                    Text("Amount paid: RM ${widget.rate}", style: TextStyle(fontWeight: FontWeight.bold)),
                  ] else ... [
                    Text("Amount paid: RM ${total.toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold)),
                  ]
                ],
              ),
              const SizedBox(height: 12),
              hasRated
                  ? _buildRatingDisplay()
                  : Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Rate button
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.mainBtnColor,
                      foregroundColor: AppTheme.whiteColor,
                    ),
                    onPressed: () {
                      //TODO: Implement rating functionality
                      // Extract the rating and review count from the caregiverRating string
                      // String rating = widget.caregiverRating.split(' ')[0];
                      // int reviewCount = int.parse(
                      //   widget.caregiverRating
                      //       .split('(')[1]
                      //       .split(' ')[0],
                      // );

                      showRatingDialog(
                        context: context,
                        caregiverName: widget.caregiver,
                        caregiverLocation: widget.caregiverLocation,
                        caregiverImage: widget.caregiverImage,
                        caregiverAge: widget.caregiverAge,
                        amount: widget.rate,
                        currentRating: '4.5',
                        currentReviewCount: 5,
                        onRatingSubmitted: (rating) {
                          print('Submitted rating: $rating');
                          setState(() {
                            hasRated = true;
                            userRating = rating;
                          });
                        },
                      );
                    },
                    child: const Text("RATE", style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            ExpansionTile(
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: EdgeInsets.all(5),
              title: Center(child: Text("View Job Details", style: TextStyle(fontSize: 13))),
              children: [
                Text(
                  widget.appliedJob,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  widget.jobDescription,
                  textAlign: TextAlign.justify,
                ),
                infoRow("Job Category", widget.category),
                infoRow("Job Type", widget.type),
                infoRow("Location", widget.city),
                infoRow("Time", widget.time),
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

  Widget _buildRatingDisplay() {
    return Column(
      children: [
        Text(
          "Thank you for rating",
          style: TextStyle(
            color: AppTheme.greyFontColor,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            return _buildStar(index + 1);
          }),
        ),
      ],
    );
  }

  Widget _buildStar(int position) {
    final difference = userRating - position + 1;

    if (difference >= 0) {
      // Full star
      return Icon(Icons.star, color: Colors.amber, size: 24);
    } else if (difference > -1 && difference < 0) {
      // Half star
      return Icon(Icons.star_half, color: Colors.amber, size: 24);
    } else {
      // Empty star
      return Icon(Icons.star_border, color: Colors.amber, size: 24);
    }
  }
}
