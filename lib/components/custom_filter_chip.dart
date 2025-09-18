import 'package:flutter/material.dart';

class CustomFilterChip extends StatelessWidget {
  final String text;
  final Color bgColor;
  final bool isSelected;
  final VoidCallback onTap;

  const CustomFilterChip({
    Key? key,
    required this.text,
    required this.bgColor,
    required this.isSelected,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFFFA726), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: const Color(0xFF130160),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.close,
                size: 16,
                color: Color(0xFF130160),
              ),
            ],
          ],
        ),
      ),
    );
  }
} 