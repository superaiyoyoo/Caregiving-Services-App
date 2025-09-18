import 'package:intl/intl.dart'; // Import the intl package for date/time parsing

double calculateAmountToPay(String workingTime, double hourlyRate) {
  // Split the working time string into start and end times
  final parts = workingTime.split(' - ');
  if (parts.length != 2) {
    // Handle invalid working time format
    print('Invalid working time format: $workingTime');
    return 0.0; // Or throw an exception
  }

  final startTimeString = parts[0].trim();
  final endTimeString = parts[1].trim();

  // Parse the start and end times
  // We need a date to parse the time correctly, so we'll use a dummy date.
  // The date itself doesn't matter for calculating the duration.
  final dateFormat = DateFormat('h:mm a'); // Format for parsing "12:00 PM"

  try {
    final startTime = dateFormat.parse(startTimeString);
    final endTime = dateFormat.parse(endTimeString);

    // Calculate the duration
    // If the end time is before the start time (e.g., 10 PM - 6 AM),
    // it means the duration spans across midnight.
    Duration duration;
    if (endTime.isBefore(startTime)) {
      // Add 24 hours to the end time to account for crossing midnight
      final endTimeNextDay = endTime.add(const Duration(days: 1));
      duration = endTimeNextDay.difference(startTime);
    } else {
      duration = endTime.difference(startTime);
    }

    // Calculate the number of hours
    final hours = duration.inMinutes / 60.0;

    // Calculate the amount to pay
    final amount = hours * hourlyRate;

    return amount;
  } catch (e) {
    // Handle parsing errors
    print('Error parsing time string: $e');
    return 0.0; // Or throw an exception
  }
}

double calculateTotalSalary(
    String jobStartDateString,
    String jobEndDateString,
    String dailyStartTimeString,
    String dailyEndTimeString,
    double hourlyRate,
    ) {
  // Date format for parsing "2025-05-11T00:00:00.000"
  final dateFormat = DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS");

  // Time format for parsing "18:00"
  final timeFormat = DateFormat('HH:mm');

  try {
    // Parse job start and end dates
    final jobStartDate = dateFormat.parse(jobStartDateString);
    final jobEndDate = dateFormat.parse(jobEndDateString);

    // Parse daily start and end times (using a dummy date for parsing time)
    final dummyDate = DateTime.now(); // Use any date, it doesn't affect time parsing
    final dailyStartTime = timeFormat.parse(dailyStartTimeString);
    final dailyEndTime = timeFormat.parse(dailyEndTimeString);

    // Calculate the number of working days
    // We add 1 because the job includes both the start and end dates
    final numberOfDays = jobEndDate.difference(jobStartDate).inDays + 1;

    // Calculate the duration of daily working hours
    Duration dailyDuration;
    // If the daily end time is before the daily start time (e.g., 22:00 - 06:00),
    // it means the duration spans across midnight.
    if (dailyEndTime.isBefore(dailyStartTime)) {
      // Add 24 hours to the daily end time to account for crossing midnight
      final dailyEndTimeNextDay = dailyEndTime.add(const Duration(days: 1));
      dailyDuration = dailyEndTimeNextDay.difference(dailyStartTime);
    } else {
      dailyDuration = dailyEndTime.difference(dailyStartTime);
    }

    // Calculate the number of daily working hours
    final dailyHours = dailyDuration.inMinutes / 60.0;

    // Calculate the total working hours over the job duration
    final totalHours = dailyHours * numberOfDays;

    // Calculate the total amount to pay
    final totalAmount = totalHours * hourlyRate;

    return totalAmount;
  } catch (e) {
    // Handle parsing errors
    print('Error calculating total salary: $e');
    return 0.0; // Or throw an exception
  }
}

int calculateNumberOfDays(
    String jobStartDateString,
    String jobEndDateString,
    ) {
  // Date format for parsing "2025-05-11T00:00:00.000"
  final dateFormat = DateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS");
  final dateFormat2 = DateFormat("dd/MM/yyyy");
  final dateFormat3 = DateFormat('EEEE, d MMMM yyyy');

  try {
    // Parse job start and end dates
    final jobStartDate = dateFormat3.parse(jobStartDateString);
    final jobEndDate = dateFormat.tryParse(jobEndDateString) ?? dateFormat2.parse(jobEndDateString);

    print('Job Start Date: $jobStartDate');
    print('Job End Date: $jobEndDate');

    // Calculate the number of working days
    // We add 1 because the job includes both the start and end dates
    final numberOfDays = jobEndDate.difference(jobStartDate).inDays + 1;

    return numberOfDays;
  } catch (e) {
    // Handle parsing errors
    print('Error calculating number of days: $e');
    return 0; // Or throw an exception
  }
}