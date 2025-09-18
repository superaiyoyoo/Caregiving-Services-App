import 'package:flutter/material.dart';

class JobCard extends StatelessWidget {
  final String title;
  final String description;
  final String location;
  final dynamic salary;
  final String jobType;
  final String category;
  final String date;
  final String? workingTime;
  final VoidCallback? onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  const JobCard({
    Key? key,
    required this.title,
    required this.description,
    required this.location,
    required this.salary,
    required this.jobType,
    required this.category,
    this.date = '',
    this.workingTime,
    this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Icon
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: _getCategoryBgColor(),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: _getCategoryIcon(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Job details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF130160),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          location,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Favorite icon - only show if onToggleFavorite is not null
                  if (onToggleFavorite != null)
                    IconButton(
                      icon: Icon(
                        isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: isFavorite ? Colors.red : Colors.grey,
                      ),
                      onPressed: onToggleFavorite,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Salary
              Row(
                children: [
                  Text(
                    _formatSalaryAmount(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF130160),
                    ),
                  ),
                  Text(
                    _formatSalarySuffix(),
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // Tags - Replace Row with Wrap to prevent overflow
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildTag(jobType, const Color(0xFFEEEEEE)),
                  _buildTag(category, const Color(0xFFEEEEEE)),
                  if (date.isNotEmpty)
                    _buildTag(date, const Color(0xFFEEEEEE)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color bgColor) {
    // Define text color based on background
    Color textColor;
    if (bgColor == const Color(0xFFE1F5FE)) { // Blue background
      textColor = Colors.blue.shade600;
    } else if (bgColor == const Color(0xFFFCE4EC)) { // Pink background
      textColor = Colors.pink.shade400;
    } else { // Grey background
      textColor = Colors.grey.shade600;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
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
    
    return Icon(iconData, color: iconColor, size: 24);
  }

  String _formatSalaryAmount() {
    // For Part time or One time jobs, we often use hourly rate
    if (jobType == 'Part time' || jobType == 'One time') {
      if (salary is int && salary < 100) {
        // If salary is less than 100, it's likely an hourly rate
        return "RM${salary.toString()}";
      } else if (salary is double && salary < 100.0) {
        return "RM${salary.toInt()}";
      }
    }
    
    // For other jobs with larger numbers (in the thousands), display as monthly
    if (salary is int) {
      return "RM${salary.toString()}";
    } else {
      return "RM${(salary as double).toInt()}";
    }
  }
  
  String _formatSalarySuffix() {
    // For Part time or One time jobs, we often use hourly rate
    if (jobType == 'Part time' || jobType == 'One time') {
      if ((salary is int && salary < 100) || (salary is double && salary < 100.0)) {
        return "/Hour";
      }
    }
    
    // For monthly salary
    return "/Month";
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
} 