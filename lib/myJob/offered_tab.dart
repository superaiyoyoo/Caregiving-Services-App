import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/offer_service.dart';
import '../theme/app_theme.dart';

class OfferedTab extends StatefulWidget {
  const OfferedTab({super.key});

  @override
  State<OfferedTab> createState() => _OfferedTabState();
}

class _OfferedTabState extends State<OfferedTab> {
  final OfferService _offerService = OfferService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _offerService.getOffersForJobSeeker(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final offers = snapshot.data ?? [];

        if (offers.isEmpty) {
          return const Center(
            child: Text(
              'No job offers available',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: offers.length,
          itemBuilder: (context, index) {
            final offer = offers[index];
            return _buildOfferCard(context, offer);
          },
        );
      },
    );
  }

  Widget _buildOfferCard(BuildContext context, Map<String, dynamic> offer) {
    final rate = offer['Salary'];
    final startTime = offer['Start Time'];
    final endTime = offer['End Time'];

    String formattedStartTime = 'N/A';
    String formattedEndTime = 'N/A';

    try {
      // Assuming the times are in 24-hour format like "18:00"
      final inputFormat = DateFormat('HH:mm');
      final outputFormat = DateFormat('h:mm a'); // Format for 12-hour with AM/PM

      if (startTime != null) {
        final startDateTime = inputFormat.parse(startTime);
        formattedStartTime = outputFormat.format(startDateTime);
      }

      if (endTime != null) {
        final endDateTime = inputFormat.parse(endTime);
        formattedEndTime = outputFormat.format(endDateTime);
      }
    } catch (e) {
      // Handle potential parsing errors
      print('Error formatting time: $e');
      // formattedStartTime and formattedEndTime will remain 'N/A'
    }

    if (offer['status'] != 'HIRED') {
      return Card(
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (offer['status'] == "DECLINED") ...[
                        Text(offer['status'], style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      ],
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: _getCategoryBgColor(offer['Category']),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Center(
                          child: _getCategoryIcon(offer['Category']),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          offer['Job Scope'] ?? 'Job Offer',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _infoRow(Icons.event, _formatDate(offer['Job Start Date']) ?? 'N/A'),
                  _infoRow(Icons.access_time_filled, '$formattedStartTime - $formattedEndTime'),
                  _infoRow(Icons.child_care, offer['Category'] ?? 'N/A'),
                  _infoRow(Icons.location_on, offer['Location'] ?? 'N/A'),
                  const SizedBox(height: 8),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (offer['JobType'] == 'Full time') ...[
                          Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(' / Month', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                        ] else if (offer['JobType'] == 'Part time') ...[
                          Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                        ] else ...[
                          Text('RM $rate', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(' / Hour', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.greyFontColor)),
                        ]
                      ]
                  ),
                  const SizedBox(height: 16),
                  if (offer['status'] == 'OFFERED') ... [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _declineOffer(offer['id']),
                            child: const Text("DECLINE"),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            style: ButtonStyle(
                                backgroundColor: WidgetStateProperty.all(AppTheme.mainBtnColor),
                                foregroundColor: WidgetStateProperty.all(AppTheme.whiteColor)
                            ),
                            onPressed: () => _acceptOffer(offer['id']),
                            child: const Text("ACCEPT"),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (offer['status'] == "DECLINED") ...[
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
                  'OFFER DECLINED',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ]
          ],
        ),
      );
    } return Container();
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acceptOffer(String offerId) async {
    final success = await _offerService.acceptOffer(offerId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job offer accepted!')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to accept offer. Please try again.')),
      );
    }
  }

  Future<void> _declineOffer(String offerId) async {
    final success = await _offerService.declineOffer(offerId);
    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job offer declined')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to decline offer. Please try again.')),
      );
    }
  }

  String? _formatDate(String? dateString) {
    if (dateString == null) return null;
    try {
      final date = DateTime.parse(dateString);
      return '${_getDayOfWeek(date)}, ${date.day} ${_getMonth(date.month)} ${date.year}';;
    } catch (e) {
      return dateString;
    }
  }

  String _getDayOfWeek(DateTime date) {
    final days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[date.weekday - 1];
  }

  String _getMonth(int month) {
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  Color _getCategoryBgColor(String? category) {
    switch (category?.toLowerCase()) {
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

  Widget _getCategoryIcon(String? category) {
    IconData iconData;
    Color iconColor;

    switch (category?.toLowerCase()) {
      case 'childcare':
      case 'child care':
        iconData = Icons.child_care;
        iconColor = Colors.red;
        break;
      case 'pet care':
        iconData = Icons.pets;
        iconColor = Colors.blue;
        break;
      case 'housekeeping':
        iconData = Icons.cleaning_services;
        iconColor = Colors.green;
        break;
      default:
        iconData = Icons.work;
        iconColor = Colors.orange;
    }

    return Icon(iconData, color: iconColor, size: 24);
  }
}