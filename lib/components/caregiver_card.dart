import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class CaregiverCard extends StatelessWidget {
  final String? name;
  final String? location;
  final int? age;
  final double? salary;
  final List<String>? jobType;
  final List<String>? jobCategory;
  final Uint8List? imageUrl;
  final String? about;  // Added About field
  final VoidCallback? onTap;

  const CaregiverCard({
    Key? key,
    required this.name,
    required this.location,
    required this.age,
    required this.salary,
    required this.jobType,
    required this.jobCategory,
    this.imageUrl,
    this.about,  // Added About field to constructor
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 5,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with image, name
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile image
                imageUrl != null && imageUrl!.isNotEmpty
                    ? CircleAvatar(
                  radius: 45,
                  backgroundImage: MemoryImage(imageUrl!),
                )
                    : const CircleAvatar(
                  radius: 45,
                  backgroundColor: Color(0xFFE0E0E0),
                  child: Icon(
                    Icons.person,
                    size: 30,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(width: 20,),

                // Right column: name, location/age, salary
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10,),
                      // Name
                      Text(
                        name ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF130160),
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Location and age
                      Text(
                        '$location • $age yrs old',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),

                      const SizedBox(height: 5),

                      // Salary(Dynamic)
                      Builder(
                        builder: (_) {
                          String salaryLabel;
                          String suffix;

                          if (jobType != null && jobType!.contains('Part Time')) {
                            salaryLabel = 'RM ${salary?.toStringAsFixed(2) ?? '0.00'}';
                            suffix = '/Hour';
                          } else {
                            salaryLabel = 'RM ${salary?.toStringAsFixed(2) ?? '0.00'}';
                            suffix = '/Month';
                          }

                          return Text(
                            '$salaryLabel $suffix',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.green,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            // About Section (Debugging and Final Check)
            if (about != null && about!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'About Me: $about',
                  style: const TextStyle(
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey,
                  ),
                  maxLines: 3,  // Limit to 3 lines
                  overflow: TextOverflow.ellipsis,  // Show '...' if text overflows
                ),
              ),


            const SizedBox(height: 15),

            // Tags
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                // Job type tags
                if (jobType != null)
                  ...jobType!.map((type) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.red[50],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      type,
                      style: const TextStyle(fontSize: 13),
                    ),
                  )),

                // Job category tags
                if (jobCategory != null)
                  ...jobCategory!.map((category) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(fontSize: 13),
                    ),
                  )),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
