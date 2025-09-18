import '../components/caregiverClass.dart';

class CaregiverFilterService {

  // Main method to filter caregivers based on filter parameters
  static List<Caregiver> filterCaregivers(List<Caregiver> caregivers,
      Map<String, dynamic> filterParams,) {
    if (filterParams.isEmpty) {
      return caregivers; // Return all caregivers if no filters applied
    }

    return caregivers.where((caregiver) {
      // Check each filter criterion
      bool passesFilter = true;

      // Check job categories filter if provided
      if (filterParams.containsKey('jobCategories')) {
        passesFilter = passesFilter && _matchesJobCategories(
            caregiver,
            filterParams['jobCategories']
        );
      }

      // Check location filter if provided
      if (filterParams.containsKey('location')) {
        passesFilter = passesFilter && _matchesLocation(
            caregiver,
            filterParams['location']
        );
      }

      // Check job type filter if provided
      if (filterParams.containsKey('jobType')) {
        passesFilter = passesFilter && _matchesJobType(
            caregiver,
            filterParams['jobType']
        );
      }

      // Check salary filters based on job type
      if (filterParams.containsKey('monthlySalary')) {
        passesFilter = passesFilter && _matchesMonthlySalary(
            caregiver,
            filterParams['monthlySalary']['min'],
            filterParams['monthlySalary']['max']
        );
      }

      if (filterParams.containsKey('hourlySalary')) {
        passesFilter = passesFilter && _matchesHourlySalary(
            caregiver,
            filterParams['hourlySalary']['min'],
            filterParams['hourlySalary']['max']
        );
      }

      return passesFilter;
    }).toList();
  }

  // Helper method to check if caregiver matches job categories filter
  static bool _matchesJobCategories(Caregiver caregiver,
      Map<String, dynamic> jobCategoriesFilter) {
    // If no job categories are selected for the caregiver, they can't match any filter
    if (caregiver.jobCategory == null || caregiver.jobCategory!.isEmpty) {
      return false;
    }

    // Convert filter keys to a more easily comparable format
    final Map<String, String> categoryMapping = {
      'childCare': 'Child Care',
      'petCare': 'Pet Care',
      'housekeeping': 'Housekeeping',
    };

    // Check if any of the caregiver's categories match the selected filters
    for (var category in caregiver.jobCategory!) {
      // For each category the caregiver has, check if it's in the selected filter categories
      for (var filterKey in jobCategoriesFilter.keys) {
        // Only check categories that are set to true in the filter
        if (jobCategoriesFilter[filterKey] == true) {
          // Compare using mapped values to ensure correct string comparison
          if (category == categoryMapping[filterKey]) {
            return true; // Caregiver has at least one matching category
          }
        }
      }
    }

    return false; // No matching categories found
  }

  // Helper method to check if caregiver matches location filter
  static bool _matchesLocation(Caregiver caregiver, String locationFilter) {
    // If caregiver has no location, they can't match any location filter
    if (caregiver.location == null || caregiver.location!.isEmpty) {
      return false;
    }

    // Check if the caregiver's location matches the filter
    // Case-insensitive comparison for better matching
    return caregiver.location!.toLowerCase() == locationFilter.toLowerCase();
  }

  // Helper method to check if caregiver matches job type filter
  static bool _matchesJobType(Caregiver caregiver, String jobTypeFilter) {
    // If caregiver has no job types, they can't match any job type filter
    if (caregiver.jobTypes == null || caregiver.jobTypes!.isEmpty) {
      return false;
    }

    // Check if the caregiver offers the filtered job type
    return caregiver.jobTypes!.any(
            (type) => type.toLowerCase() == jobTypeFilter.toLowerCase()
    );
  }

  // Helper method to check if caregiver's monthly salary is within the filter range
  static bool _matchesMonthlySalary(Caregiver caregiver,
      double minSalary,
      double maxSalary) {
    // If caregiver has no monthly salary specified, they don't match this filter
    if (caregiver.monthlySalary == null) {
      return false;
    }

    // Check if the caregiver's salary is within the specified range
    return caregiver.monthlySalary! >= minSalary &&
        caregiver.monthlySalary! <= maxSalary;
  }

  // Helper method to check if caregiver's hourly salary is within the filter range
  static bool _matchesHourlySalary(Caregiver caregiver,
      double minSalary,
      double maxSalary) {
    // If caregiver has no hourly salary specified, they don't match this filter
    if (caregiver.hourlySalary == null) {
      return false;
    }

    // Check if the caregiver's hourly rate is within the specified range
    return caregiver.hourlySalary! >= minSalary &&
        caregiver.hourlySalary! <= maxSalary;
  }

  static List<Map<String, dynamic>> getFilterChipsFromFilter(Map<String, dynamic> filters) {
    List<Map<String, dynamic>> chips = [];

    // Process job type filters
    if (filters.containsKey('jobTypes') && filters['jobTypes'] != null) {
      List<String> jobTypes = List<String>.from(filters['jobTypes']);
      for (String type in jobTypes) {
        chips.add({
          'id': 'jobType_$type',
          'label': 'Job: $type',
          'filterType': 'jobType',
          'value': type,
        });
      }
    }

    // Process job category filters
    if (filters.containsKey('jobCategory') && filters['jobCategory'] != null) {
      List<String> categories = List<String>.from(filters['jobCategory']);
      for (String category in categories) {
        chips.add({
          'id': 'jobCategory_$category',
          'label': 'Category: $category',
          'filterType': 'jobCategory',
          'value': category,
        });
      }
    }

    // Process age range filter
    if (filters.containsKey('ageRange') &&
        filters['ageRange'] != null &&
        filters['ageRange'] is Map<String, dynamic>) {

      int? minAge = filters['ageRange']['min'];
      int? maxAge = filters['ageRange']['max'];

      if (minAge != null && maxAge != null) {
        chips.add({
          'id': 'ageRange',
          'label': 'Age: $minAge-$maxAge',
          'filterType': 'ageRange',
          'value': {'min': minAge, 'max': maxAge},
        });
      }
    }

    // Process salary range filter
    if (filters.containsKey('salaryRange') &&
        filters['salaryRange'] != null &&
        filters['salaryRange'] is Map<String, dynamic>) {

      double? minSalary = filters['salaryRange']['min']?.toDouble();
      double? maxSalary = filters['salaryRange']['max']?.toDouble();

      if (minSalary != null && maxSalary != null) {
        chips.add({
          'id': 'salaryRange',
          'label': 'Salary: \$${minSalary.toInt()}-\$${maxSalary.toInt()}',
          'filterType': 'salaryRange',
          'value': {'min': minSalary, 'max': maxSalary},
        });
      }
    }

    // Process location filter
    if (filters.containsKey('location') &&
        filters['location'] != null &&
        filters['location'].toString().isNotEmpty) {

      String location = filters['location'].toString();

      chips.add({
        'id': 'location_$location',
        'label': 'Location: $location',
        'filterType': 'location',
        'value': location,
      });
    }

    return chips;
  }
}