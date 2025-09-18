import 'package:flutter/material.dart';
import '../Screens/job_provider_filter_screen.dart';
import '../Screens/job_seeker_filter_screen.dart';

// Utility class to handle search and filtering for caregivers
class SearchFilterService {
  // Function to search caregivers based on a query
  static List<Map<String, dynamic>> searchCaregivers(
      String query,
      List<Map<String, dynamic>> caregivers
      ) {
    if (query.isEmpty) {
      return List.from(caregivers);
    }

    return caregivers.where((caregiver) {
      final searchLower = query.toLowerCase();
      final salaryValue = caregiver['monthlySalary'] as double;

      // Search in text fields
      final name = caregiver['name'].toString().toLowerCase();
      final jobCategory = caregiver['jobCategory'].toString().toLowerCase();
      final jobTypes = caregiver['jobTypes'].toString().toLowerCase();
      final location = caregiver['location'].toString().toLowerCase();

      // Search in numeric fields - convert to strings for search
      final salary = caregiver['monthlySalary'].toString().toLowerCase();

      // Name match - highest priority
      if (name.contains(searchLower)) {
        return true;
      }

      // Location match - special handling for KL/Kuala Lumpur
      if (location.contains(searchLower) ||
          (searchLower.contains('kl') && location.contains('kuala lumpur')) ||
          (searchLower.contains('kuala lumpur') && location.contains('kl'))) {
        return true;
      }

      // Salary match - search for exact value or keywords
      if (salary.contains(searchLower) ||
          (searchLower.contains('low') && salaryValue < 3000) ||
          (searchLower.contains('medium') && salaryValue >= 3000 && salaryValue < 4000) ||
          (searchLower.contains('high') && salaryValue >= 4000)) {
        return true;
      }

      // Job category matches
      if (jobCategory.contains(searchLower) ||
          (searchLower.contains('child') && jobCategory == 'childcare') ||
          (searchLower.contains('pet') && jobCategory == 'pet care') ||
          (searchLower.contains('house') && jobCategory == 'housekeeping')) {
        return true;
      }

      // Job type matches
      if (jobTypes.contains(searchLower) ||
          (searchLower.contains('full') && jobTypes == 'full time') ||
          (searchLower.contains('part') && jobTypes == 'part time') ||
          (searchLower.contains('one') && jobTypes == 'one time')) {
        return true;
      }
      return false;
    }).toList();
  }

  // Add similar function but for jobs
  static List<Map<String, dynamic>> searchJobs(
      String query,
      List<Map<String, dynamic>> jobs
      ) {
    if (query.isEmpty) {
      return List.from(jobs);
    }

    return jobs.where((job) {
      final searchLower = query.toLowerCase();

      try {
        // Search in text fields
        final title = job['title']?.toString().toLowerCase() ?? '';
        final employer = job['employer']?.toString().toLowerCase() ?? '';
        final location = job['location']?.toString().toLowerCase() ?? '';
        final jobType = job['jobType']?.toString().toLowerCase() ?? '';
        final category = job['category']?.toString().toLowerCase() ?? '';
        final description = job['description']?.toString().toLowerCase() ?? '';

        // Search in numeric fields - convert to strings for search
        final salary = job['salary']?.toString().toLowerCase() ?? '';
        final monthlySalary = job['monthlySalary']?.toString().toLowerCase() ?? '';
        final hourlySalary = job['hourlySalary']?.toString().toLowerCase() ?? '';
        final hourlyRate = job['hourlyRate']?.toString().toLowerCase() ?? '';

        // Check job type for salary context
        bool isMonthlyJob = false;
        bool isHourlyJob = false;
        
        if (job.containsKey('jobType')) {
          final jobTypeStr = job['jobType']?.toString().toLowerCase() ?? '';
          isMonthlyJob = jobTypeStr == 'full time' || jobTypeStr == 'fulltime';
          isHourlyJob = jobTypeStr == 'part time' || jobTypeStr == 'parttime' || 
                      jobTypeStr == 'one time' || jobTypeStr == 'onetime';
        } else if (job.containsKey('timeType')) {
          final timeTypeStr = job['timeType']?.toString().toLowerCase() ?? '';
          isMonthlyJob = timeTypeStr == 'full time' || timeTypeStr == 'fulltime';
          isHourlyJob = timeTypeStr == 'part time' || timeTypeStr == 'parttime' || 
                      timeTypeStr == 'one time' || timeTypeStr == 'onetime';
        }

        // Title match - highest priority
        if (title.contains(searchLower)) {
          return true;
        }

        // Employer match
        if (employer.contains(searchLower)) {
          return true;
        }

        // Job details match
        if (category.contains(searchLower) ||
            jobType.contains(searchLower) ||
            description.contains(searchLower)) {
          return true;
        }

        // Location match - special handling for KL/Kuala Lumpur
        if ((searchLower == 'kl' || searchLower == 'kuala lumpur') && 
            (location.contains('kl') || location.contains('kuala lumpur'))) {
          return true;
        } else if (location.contains(searchLower)) {
          return true;
        }

        // Monthly Salary specific search
        if (searchLower.contains('/month') || searchLower.contains('monthly')) {
          // Only match monthly salary jobs
          if (isMonthlyJob || job.containsKey('monthlySalary')) {
            // Check if any numeric part matches
            String numericPart = searchLower.replaceAll(RegExp(r'[^0-9-]'), '');
            if (numericPart.isNotEmpty) {
              if (monthlySalary.contains(numericPart) || 
                  (isMonthlyJob && salary.contains(numericPart))) {
                return true;
              }
            } else {
              // If just searching for "monthly salary" without numbers
              return true;
            }
          }
          return false;
        }
        
        // Hourly Salary specific search
        if (searchLower.contains('/hour') || searchLower.contains('hourly')) {
          // Only match hourly salary jobs
          if (isHourlyJob || job.containsKey('hourlySalary') || job.containsKey('hourlyRate')) {
            // Check if any numeric part matches
            String numericPart = searchLower.replaceAll(RegExp(r'[^0-9-]'), '');
            if (numericPart.isNotEmpty) {
              if (hourlySalary.contains(numericPart) || 
                  hourlyRate.contains(numericPart) || 
                  (isHourlyJob && salary.contains(numericPart))) {
                return true;
              }
            } else {
              // If just searching for "hourly salary" without numbers
              return true;
            }
          }
          return false;
        }

        // Generic salary match for RM values
        if (searchLower.contains('rm') || searchLower.contains('\$')) {
          String numericPart = searchLower.replaceAll(RegExp(r'[^0-9-]'), '');
          if (numericPart.isNotEmpty) {
            if (monthlySalary.contains(numericPart) || 
                hourlySalary.contains(numericPart) || 
                hourlyRate.contains(numericPart) || 
                salary.contains(numericPart)) {
              return true;
            }
          }
        }
        
        // Simple salary match
        if (salary.contains(searchLower) || 
            monthlySalary.contains(searchLower) || 
            hourlySalary.contains(searchLower) ||
            hourlyRate.contains(searchLower)) {
          return true;
        }
        
        // Add specific salary range searches
        if (job['salary'] is num) {
          final salaryNum = job['salary'] as num;
          if (searchLower.contains('low') && salaryNum < 3.0) {
            return true;
          } else if (searchLower.contains('medium') && salaryNum >= 3.0 && salaryNum < 4.0) {
            return true;
          } else if (searchLower.contains('high') && salaryNum >= 4.0) {
            return true;
          }
        }

        // Category matches with improved fuzzy matching
        if (searchLower.contains('child') && (category == 'childcare' || category == 'child care')) {
          return true;
        }

        if (searchLower.contains('pet') && (category == 'pet care' || category.contains('pet'))) {
          return true;
        }

        if (searchLower.contains('house') && (category == 'housekeeping' || category.contains('house'))) {
          return true;
        }

        // Job type matches with improved fuzzy matching
        if ((searchLower.contains('full') || searchLower == 'ft') && 
            (jobType == 'full time' || jobType == 'fulltime')) {
          return true;
        }

        if ((searchLower.contains('part') || searchLower == 'pt') && 
            (jobType == 'part time' || jobType == 'parttime')) {
          return true;
        }

        if (searchLower.contains('one') && 
            (jobType == 'one time' || jobType == 'onetime')) {
          return true;
        }

        return false;
      } catch (e) {
        print('Error in searchJobs: $e');
        return false;
      }
    }).toList();
  }

  // Function to apply active filters
  static List<Map<String, dynamic>> applyFilters(
      List<Map<String, dynamic>> items,
      Map<String, dynamic>? filters
      ) {
    if (filters == null || filters.isEmpty) {
      return items;
    }

    return items.where((item) {
      bool matchesFilters = true;

      try {
        // Filter by job category/specialization
        if (filters.containsKey('jobCategories')) {
          final categories = filters['jobCategories'] as Map<String, dynamic>;
          bool anyCategorySelected = categories.values.any((value) => value == true);

          if (anyCategorySelected) {
            bool categoryMatches = false;
            final specialization = item.containsKey('specialization')
                ? item['specialization']?.toString().toLowerCase() ?? ''
                : item['category']?.toString().toLowerCase() ?? '';

            if (categories['childCare'] && 
                (specialization.contains('childcare') || 
                 specialization.contains('child care') ||
                 specialization.contains('child'))) {
              categoryMatches = true;
            }

            if (categories['petCare'] && specialization.contains('pet')) {
              categoryMatches = true;
            }

            if (categories['housekeeping'] && specialization.contains('housekeeping')) {
              categoryMatches = true;
            }

            matchesFilters = matchesFilters && categoryMatches;
          }
        }

        // Filter by location
        if (filters.containsKey('location') && filters['location'] != null) {
          final filterLocation = filters['location'].toString().toLowerCase();
          if (filterLocation.isNotEmpty && filterLocation != 'any') {
            final itemLocation = item['location']?.toString().toLowerCase() ?? '';

            // Handle KL and Kuala Lumpur as equivalent
            bool locationMatches = false;
            if ((filterLocation == 'kl' && (itemLocation.contains('kl') || itemLocation.contains('kuala lumpur'))) ||
                (filterLocation == 'kuala lumpur' && (itemLocation.contains('kl') || itemLocation.contains('kuala lumpur')))) {
              locationMatches = true;
            } else {
              // For other locations, perform normal contains check
              locationMatches = itemLocation.contains(filterLocation);
            }
            
            matchesFilters = matchesFilters && locationMatches;
          }
        }

        // Filter by job type
        if (filters.containsKey('jobType') && filters['jobType'] != null) {
          final jobType = filters['jobType'].toString().toLowerCase();
          
          bool jobTypeMatches = false;
          
          // First check if item has jobType field
          if (item.containsKey('jobType')) {
            final itemJobType = item['jobType'].toString().toLowerCase();
            jobTypeMatches = itemJobType == jobType || 
                             (jobType == 'full time' && itemJobType == 'fulltime') ||
                             (jobType == 'part time' && itemJobType == 'parttime') ||
                             (jobType == 'one time' && itemJobType == 'onetime');
          }
          // Then check if it has jobTypes field (array)
          else if (item.containsKey('jobTypes')) {
            final jobTypes = item['jobTypes'];
            if (jobTypes is List) {
              jobTypeMatches = jobTypes.any((type) => 
                type.toString().toLowerCase() == jobType ||
                (jobType == 'full time' && type.toString().toLowerCase() == 'fulltime') ||
                (jobType == 'part time' && type.toString().toLowerCase() == 'parttime') ||
                (jobType == 'one time' && type.toString().toLowerCase() == 'onetime')
              );
            } else if (jobTypes is String) {
              final jobTypesStr = jobTypes.toString().toLowerCase();
              jobTypeMatches = jobTypesStr == jobType || 
                               (jobType == 'full time' && jobTypesStr == 'fulltime') ||
                               (jobType == 'part time' && jobTypesStr == 'parttime') ||
                               (jobType == 'one time' && jobTypesStr == 'onetime');
            }
          }
          
          matchesFilters = matchesFilters && jobTypeMatches;
        }

        // Filter by monthly salary
        if (filters.containsKey('monthlySalary') && filters['monthlySalary'] != null) {
          final monthlySalary = filters['monthlySalary'] as Map<String, dynamic>;
          final min = monthlySalary['min'] as int;
          final max = monthlySalary['max'] as int;

          // Check if this is a monthly salary job (not hourly)
          // First, check explicitly set job types
          bool isMonthlyJob = false;
          
          if (item.containsKey('jobType')) {
            final jobTypeStr = item['jobType']?.toString().toLowerCase() ?? '';
            isMonthlyJob = jobTypeStr == 'full time' || jobTypeStr == 'fulltime';
          } else if (item.containsKey('timeType')) {
            final timeTypeStr = item['timeType']?.toString().toLowerCase() ?? '';
            isMonthlyJob = timeTypeStr == 'full time' || timeTypeStr == 'fulltime';
          }
          
          // Only apply monthly salary filter to jobs with monthlySalary or Full time jobs
          if (isMonthlyJob || item.containsKey('monthlySalary')) {
            // Get the salary value safely
            num? salary;
            if (item.containsKey('monthlySalary') && item['monthlySalary'] != null) {
              salary = item['monthlySalary'] is num ? item['monthlySalary'] : null;
            } else if (isMonthlyJob && item.containsKey('salary') && item['salary'] != null) {
              salary = item['salary'] is num ? item['salary'] : null;
            }

            if (salary != null) {
              matchesFilters = matchesFilters && (salary >= min && salary <= max);
            } else {
              // If monthly salary is not found for a monthly job, this item doesn't match
              matchesFilters = false;
            }
          } else {
            // This is not a monthly salary job, so it doesn't match the monthly salary filter
            matchesFilters = false;
          }
        }

        // Filter by hourly salary
        if (filters.containsKey('hourlySalary') && filters['hourlySalary'] != null) {
          final hourlySalary = filters['hourlySalary'] as Map<String, dynamic>;
          final min = hourlySalary['min'] as int;
          final max = hourlySalary['max'] as int;

          // Check if this is an hourly job (not monthly)
          bool isHourlyJob = false;
          
          if (item.containsKey('jobType')) {
            final jobTypeStr = item['jobType']?.toString().toLowerCase() ?? '';
            isHourlyJob = jobTypeStr == 'part time' || jobTypeStr == 'parttime' || 
                        jobTypeStr == 'one time' || jobTypeStr == 'onetime';
          } else if (item.containsKey('timeType')) {
            final timeTypeStr = item['timeType']?.toString().toLowerCase() ?? '';
            isHourlyJob = timeTypeStr == 'part time' || timeTypeStr == 'parttime' || 
                        timeTypeStr == 'one time' || timeTypeStr == 'onetime';
          }

          // Only apply hourly salary filter to jobs with hourlySalary or Part time/One time jobs
          if (isHourlyJob || item.containsKey('hourlySalary') || item.containsKey('hourlyRate')) {
            // Get the hourly salary value safely
            num? salary;
            if (item.containsKey('hourlySalary') && item['hourlySalary'] != null) {
              salary = item['hourlySalary'] is num ? item['hourlySalary'] : null;
            } else if (item.containsKey('hourlyRate') && item['hourlyRate'] != null) {
              salary = item['hourlyRate'] is num ? item['hourlyRate'] : null;
            } else if (isHourlyJob && item.containsKey('salary') && item['salary'] != null) {
              salary = item['salary'] is num ? item['salary'] : null;
            }

            if (salary != null) {
              matchesFilters = matchesFilters && (salary >= min && salary <= max);
            } else {
              // If hourly salary is not found for an hourly job, this item doesn't match
              matchesFilters = false;
            }
          } else {
            // This is not an hourly job, so it doesn't match the hourly salary filter
            matchesFilters = false;
          }
        }

        return matchesFilters;
      } catch (e) {
        print('Error in applyFilters: $e');
        return false;
      }
    }).toList();
  }

  static List<Map<String, dynamic>> applyFilterspro(
      List<Map<String, dynamic>> items,
      Map<String, dynamic>? filters
      ) {
    if (filters == null || filters.isEmpty) {
      return items;
    }

    return items.where((item) {
      bool matchesFilters = true;

      // Filter by job category/specialization
      if (filters.containsKey('jobCategories')) {
        final categories = filters['jobCategories'] as Map<String, dynamic>;
        bool anyCategorySelected = categories.values.any((value) => value == true);

        if (anyCategorySelected) {
          final itemCategories = (item['jobCategory'] as List<dynamic>?)
              ?.map((e) => e.toString().toLowerCase())
              .toList() ?? [];

          bool categoryMatches = false;

          if (categories['childCare'] &&
              itemCategories.any((c) => c.contains('childcare') || c.contains('child care'))) {
            categoryMatches = true;
          }

          if (categories['petCare'] &&
              itemCategories.any((c) => c.contains('pet'))) {
            categoryMatches = true;
          }

          if (categories['housekeeping'] &&
              itemCategories.any((c) => c.contains('housekeeping'))) {
            categoryMatches = true;
          }

          matchesFilters = matchesFilters && categoryMatches;
        }
      }


      // Filter by location
      if (filters.containsKey('location')) {
        final filterLocation = filters['location'].toString().toLowerCase();
        final itemLocation = item['location'].toString().toLowerCase();

        // Handle KL and Kuala Lumpur as equivalent
        if ((filterLocation == 'kl' && (itemLocation.contains('kl') || itemLocation.contains('kuala lumpur'))) ||
            (filterLocation == 'kuala lumpur' && (itemLocation.contains('kl') || itemLocation.contains('kuala lumpur')))) {
          // Location matches
        } else {
          // For other locations, perform normal contains check
          matchesFilters = matchesFilters && itemLocation.contains(filterLocation);
        }
      }

      // Filter by job type
      if (filters.containsKey('jobType')) {
        final jobType = filters['jobType'].toString().toLowerCase();
        final jobTypes = (item['jobTypes'] as List<dynamic>?)
            ?.map((e) => e.toString().toLowerCase())
            .toList() ?? [];

        matchesFilters = matchesFilters && jobTypes.contains(jobType);
      }


      // Filter by salary
      if (filters.containsKey('monthlySalary')) {
        final monthlySalary = filters['monthlySalary'] as Map<String, dynamic>;
        final min = monthlySalary['min'] as int;
        final max = monthlySalary['max'] as int;

        // Get the salary without converting to another unit
        final salary = item.containsKey('monthlySalary')
            ? (item['monthlySalary']) ?? item['salary']
            : (item['salary']) ? item['salary'] : (item['salary']).toInt();

        matchesFilters = matchesFilters && (salary >= min && salary <= max);
      }

      // Filter by hourly salary
      if (filters.containsKey('hourlySalary')) {
        final hourlySalary = filters['hourlySalary'] as Map<String, dynamic>;
        final min = hourlySalary['min'] as int;
        final max = hourlySalary['max'] as int;

        // Get the hourly salary without conversion
        final salary = item.containsKey('hourlySalary')
            ? (item['hourlySalary']) ?? item['salary']
            : item.containsKey('hourlyRate')
            ? (item['hourlyRate'] as int?) ?? (item['hourlyRate'] as double).toInt()
            : (item['salary'] is int) ? item['salary'] : (item['salary'] as double).toInt();

        matchesFilters = matchesFilters && (salary >= min && salary <= max);
      }

      return matchesFilters;
    }).toList();
  }

  // Generate filter chips from active filters
  static List<String> getFilterChipsFromFilter(Map<String, dynamic> filters) {
    List<String> filterChips = [];

    // Handle job categories
    if (filters.containsKey('jobCategories')) {
      final categories = filters['jobCategories'] as Map<String, dynamic>;
      if (categories['childCare']) {
        filterChips.add('Child Care');
      }
      if (categories['petCare']) {
        filterChips.add('Pet Care');
      }
      if (categories['housekeeping']) {
        filterChips.add('Housekeeping');
      }
    }

    // Handle location filter
    if (filters.containsKey('location')) {
      final location = filters['location'] as String;
      if (location.isNotEmpty) {
        filterChips.add('Location: $location');
      }
    }

    // Handle job type filter
    if (filters.containsKey('jobType')) {
      final jobType = filters['jobType'] as String;
      filterChips.add('Job Type: $jobType');
    }

    // Handle salary filters
    if (filters.containsKey('monthlySalary')) {
      final monthlySalary = filters['monthlySalary'] as Map<String, dynamic>;
      filterChips.add('RM ${monthlySalary['min']}-${monthlySalary['max']}/Month');
    }

    if (filters.containsKey('hourlySalary')) {
      final hourlySalary = filters['hourlySalary'] as Map<String, dynamic>;
      filterChips.add('RM ${hourlySalary['min']}-${hourlySalary['max']}/Hour');
    }

    return filterChips;
  }

  // Update filter after removing a filter chip
  static Map<String, dynamic>? updateFilterAfterChipRemoval(
      Map<String, dynamic>? filters,
      String chipText
      ) {
    if (filters == null) return null;

    Map<String, dynamic> updatedFilters = Map.from(filters);

    // Handle category filters
    if (chipText == 'Child Care' && updatedFilters.containsKey('jobCategories')) {
      (updatedFilters['jobCategories'] as Map<String, dynamic>)['childCare'] = false;
    } else if (chipText == 'Pet Care' && updatedFilters.containsKey('jobCategories')) {
      (updatedFilters['jobCategories'] as Map<String, dynamic>)['petCare'] = false;
    } else if (chipText == 'Housekeeping' && updatedFilters.containsKey('jobCategories')) {
      (updatedFilters['jobCategories'] as Map<String, dynamic>)['housekeeping'] = false;
    }
    // Handle job type filter
    else if (chipText.startsWith('Job Type:')) {
      updatedFilters.remove('jobType');
    }
    // Handle location filter
    else if (chipText.startsWith('Location:')) {
      updatedFilters.remove('location');
    }
    // Handle salary filters
    else if (chipText.contains('/Month')) {
      updatedFilters.remove('monthlySalary');
    } else if (chipText.contains('/Hour')) {
      updatedFilters.remove('hourlySalary');
    }

    // Check if we need to remove entire category filter section
    if (updatedFilters.containsKey('jobCategories')) {
      final categories = updatedFilters['jobCategories'] as Map<String, dynamic>;
      if (!categories['childCare'] && !categories['petCare'] && !categories['housekeeping']) {
        updatedFilters.remove('jobCategories');
      }
    }

    // If no more filters left, return null
    if (updatedFilters.isEmpty) {
      return null;
    }

    return updatedFilters;
  }

  // Show filter dialog and return results
  static Future<Map<String, dynamic>?> showFilterDialog(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FilterScreen()),
    );

    if (result != null && result is Map<String, dynamic>) {
      return result;
    }

    return null;
  }

  // Show job seeker filter dialog and return results
  static Future<Map<String, dynamic>?> showJobSeekerFilterDialog(BuildContext context) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const JobSeekerFilterScreen()),
    );

    if (result != null && result is Map<String, dynamic>) {
      return result;
    }

    return null;
  }
}

// Widget to build a filter chip
class FilterChipWidget extends StatelessWidget {
  final String text;
  final Color bgColor;
  final bool isSelected;
  final VoidCallback? onTap;

  const FilterChipWidget({
    Key? key,
    required this.text,
    required this.bgColor,
    required this.isSelected,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: isSelected ? Border.all(color: const Color(0xFFFFA726), width: 1) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF130160) : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              const Icon(Icons.close, size: 16, color: Color(0xFF130160)),
            ]
          ],
        ),
      ),
    );
  }
}