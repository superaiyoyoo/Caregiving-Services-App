import 'package:flutter/material.dart';
import 'package:mobile_assignmt/services/application_service.dart';

import '../theme/app_theme.dart';

class PaymentMethodPage extends StatefulWidget {
  final String jobId;
  final String providerId;
  final String seekerId;

  const PaymentMethodPage({
    super.key,
    required this.providerId,
    required this.jobId,
    required this.seekerId,
  });

  @override
  PaymentMethodPageState createState() => PaymentMethodPageState();
}

class PaymentMethodPageState extends State<PaymentMethodPage> {
  String? selectedMethod;

  final List<Map<String, dynamic>> methods = [
    {
      "name": "Credit / Debit Card",
      "icon": Icons.credit_card,
      "useIcon": true
    },
    {
      "name": "Online Banking",
      "icon": Icons.account_balance,
      "useIcon": true
    },
    {
      "name": "Touch n Go eWallet",
      "icon": "assets/images/tng_logo.png",
      "useIcon": false
    },
    {
      "name": "DuitNow",
      "icon": "assets/images/duitnow_logo.png",
      "useIcon": false
    },
  ];

  void _showSuccessDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 80,
              ),
              const SizedBox(height: 20),
              Text(
                'Payment Successful!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.mainFontColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your payment has been processed successfully.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.mainBtnColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(); // Return to previous screen
                },
                child: const Text('DONE'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Choose Payment Method'),
        backgroundColor: AppTheme.backgroundColor,
        foregroundColor: AppTheme.mainFontColor,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 20),
              itemCount: methods.length,
              itemBuilder: (context, index) {
                final method = methods[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    // borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey,
                        spreadRadius: 1,
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: InkWell(
                    onTap: () => setState(() => selectedMethod = method['name']),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 70,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          // Left: Icon or Image
                          Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            child: method['useIcon']
                              ? Icon(method['icon'], size: 28, color: AppTheme.mainBtnColor,)
                              : Image.asset(method['icon'], width: 36, height: 36,),
                          ),
                          const SizedBox(width: 20),

                          // Middle: Text
                          Expanded(
                            child: Text(
                              method['name'],
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),

                          // Right: Radio button
                          Radio<String>(
                            value: method['name'],
                            groupValue: selectedMethod,
                            onChanged: (val) => setState(() => selectedMethod = val),
                            activeColor: AppTheme.mainBtnColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.mainBtnColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: Colors.grey,
                    ),
                    onPressed: selectedMethod != null ? () {
                      ApplicationService().updatePaidJobStatus(widget.jobId, widget.providerId, widget.seekerId);
                      _showSuccessDialog();
                    } : null,
                    child: const Text(
                      'CONFIRM SELECTION',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}