import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

class CustomCalendar extends StatefulWidget {
  final DateTime initialFocusedDay;
  final DateTime? initialSelectedDay;
  final Function(DateTime) onDateSelected;
  final bool allowPastDates;
  
  const CustomCalendar({
    Key? key,
    required this.initialFocusedDay,
    this.initialSelectedDay,
    required this.onDateSelected,
    this.allowPastDates = false,
  }) : super(key: key);

  @override
  State<CustomCalendar> createState() => _CustomCalendarState();
}

class _CustomCalendarState extends State<CustomCalendar> {
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  int _displayedYear = 0;
  int _displayedMonth = 0;
  // Add new variables to track user selections in the dialog
  int _tempYear = 0;
  int _tempMonth = 0;
  
  // Calculate the available date range
  late DateTime _firstDay;
  late DateTime _lastDay;
  
  @override
  void initState() {
    super.initState();
    // Initialize available date range
    _firstDay = widget.allowPastDates ? DateTime(1950, 1, 1) : DateTime.now();
    _lastDay = DateTime.now().add(const Duration(days: 365 * 10));
    
    // Ensure focusedDay is within bounds
    _focusedDay = _ensureDateInRange(widget.initialFocusedDay);
    _selectedDay = widget.initialSelectedDay != null ? 
                   _ensureDateInRange(widget.initialSelectedDay!) : 
                   null;
    
    _displayedYear = _focusedDay.year;
    _displayedMonth = _focusedDay.month;
    _tempYear = _displayedYear;
    _tempMonth = _displayedMonth;
  }
  
  // Helper to ensure a date is within the allowed range
  DateTime _ensureDateInRange(DateTime date) {
    final firstDay = widget.allowPastDates ? DateTime(1950, 1, 1) : DateTime.now();
    final lastDay = widget.allowPastDates ? 
                   DateTime.now().add(const Duration(days: 365 * 10)) : 
                   DateTime(2030, 12, 31); // Extended to end of 2030 for post jobs
    
    if (date.isBefore(firstDay)) {
      return firstDay;
    } else if (date.isAfter(lastDay)) {
      return lastDay;
    }
    return date;
  }
  
  void _onPageChanged(DateTime focusedDay) {
    setState(() {
      _focusedDay = _ensureDateInRange(focusedDay);
      _displayedYear = _focusedDay.year;
      _displayedMonth = _focusedDay.month;
      _tempYear = _displayedYear;
      _tempMonth = _displayedMonth;
    });
  }
  
  void _showMonthYearPicker() {
    // Initialize temporary variables with current values
    _tempYear = _displayedYear;
    _tempMonth = _displayedMonth;
    
    // Calculate valid year range
    final DateTime firstDay = widget.allowPastDates ? DateTime(1950, 1, 1) : DateTime.now();
    final DateTime lastDay = widget.allowPastDates ? 
                         DateTime.now().add(const Duration(days: 365 * 10)) : 
                         DateTime(2030, 12, 31); // Extended to end of 2030 for post jobs
    final int minYear = firstDay.year;
    final int maxYear = lastDay.year;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              title: const Text(
                'Select Month and Year', 
                style: TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              content: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Year selector
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Row(
                        children: [
                          const Text(
                            'Year:',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButton<int>(
                                value: _tempYear,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down, color: Colors.blue),
                                style: const TextStyle(color: Colors.black),
                                underline: Container(height: 0),
                                dropdownColor: Colors.white,
                                onChanged: (int? newValue) {
                                  if (newValue != null) {
                                    setDialogState(() {
                                      _tempYear = newValue;
                                    });
                                  }
                                },
                                items: List.generate(
                                  maxYear - minYear + 1,
                                  (index) => DropdownMenuItem<int>(
                                    value: minYear + index,
                                    child: Text('${minYear + index}'),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Month selector
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Row(
                        children: [
                          const Text(
                            'Month:',
                            style: TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: DropdownButton<int>(
                                value: _tempMonth,
                                isExpanded: true,
                                icon: const Icon(Icons.arrow_drop_down, color: Colors.blue),
                                style: const TextStyle(color: Colors.black),
                                underline: Container(height: 0),
                                dropdownColor: Colors.white,
                                onChanged: (int? newValue) {
                                  if (newValue != null) {
                                    setDialogState(() {
                                      _tempMonth = newValue;
                                    });
                                  }
                                },
                                items: List.generate(
                                  12,
                                  (index) => DropdownMenuItem<int>(
                                    value: index + 1,
                                    child: Text(
                                      _getMonthName(index + 1),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('CANCEL'),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.blue,
                  ),
                  onPressed: () {
                    // Create the new potential date
                    final newDate = DateTime(_tempYear, _tempMonth, 1);
                    
                    // Check if the date is valid before applying
                    if ((newDate.isAfter(firstDay) || isSameDay(newDate, firstDay)) && 
                        (newDate.isBefore(lastDay) || isSameDay(newDate, lastDay))) {
                      setState(() {
                        _displayedYear = _tempYear;
                        _displayedMonth = _tempMonth;
                        _focusedDay = newDate;
                      });
                    } else {
                      // If invalid date, show a message to the user
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Selected date must be between ${_getShortMonthName(firstDay.month)} ${firstDay.year} and ${_getShortMonthName(lastDay.month)} ${lastDay.year}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }
                    Navigator.of(context).pop();
                  },
                  child: const Text('OK'),
                ),
              ],
            );
          }
        );
      },
    );
  }
  
  @override
  Widget build(BuildContext context) {
    // Ensure the first and last day are correctly defined
    final firstDay = widget.allowPastDates ? DateTime(1950, 1, 1) : DateTime.now();
    final lastDay = widget.allowPastDates ? 
                  DateTime.now().add(const Duration(days: 365 * 10)) : 
                  DateTime(2030, 12, 31); // Extended to end of 2030 for post jobs
                  
    final selectedDate = _selectedDay != null ? 
                  DateFormat('EEEE, d MMMM yyyy').format(_selectedDay!) :
                  '';
                  
    return Center(
      child: Container(
        width: 350,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Date header with toggle
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  // Calendar icon
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.calendar_today,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Date display
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Date',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        if (_selectedDay != null)
                          Text(
                            selectedDate,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.blue,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Month & Year header with navigation
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Month and year with dropdown
                  GestureDetector(
                    onTap: _showMonthYearPicker,
                    child: Row(
                      children: [
                        Text(
                          '${_getMonthName(_focusedDay.month)} ${_focusedDay.year}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_ios,
                          size: 14,
                          color: Colors.blue,
                        ),
                      ],
                    ),
                  ),
                  // Navigation arrows
                  Row(
                    children: [
                      // Previous month
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _focusedDay = DateTime(
                              _focusedDay.year,
                              _focusedDay.month - 1,
                              1,
                            );
                            _displayedYear = _focusedDay.year;
                            _displayedMonth = _focusedDay.month;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.chevron_left,
                            color: Colors.blue,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Next month
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _focusedDay = DateTime(
                              _focusedDay.year,
                              _focusedDay.month + 1,
                              1,
                            );
                            _displayedYear = _focusedDay.year;
                            _displayedMonth = _focusedDay.month;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.chevron_right,
                            color: Colors.blue,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Weekday headers
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'].map((day) => 
                  SizedBox(
                    width: 40,
                    child: Text(
                      day,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade400,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                ).toList(),
              ),
            ),
            
            // Calendar grid
            TableCalendar(
              firstDay: firstDay,
              lastDay: lastDay,
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              enabledDayPredicate: widget.allowPastDates ? null : (day) {
                final now = DateTime.now();
                return !day.isBefore(DateTime(now.year, now.month, now.day));
              },
              headerVisible: false, // We have our custom header
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: _onPageChanged,
              calendarStyle: CalendarStyle(
                isTodayHighlighted: true,
                todayDecoration: BoxDecoration(
                  color: Colors.transparent,
                  shape: BoxShape.circle,
                ),
                todayTextStyle: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
                selectedDecoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: const TextStyle(
                  color: Colors.blue,
                  fontWeight: FontWeight.bold,
                ),
                defaultTextStyle: const TextStyle(color: Colors.black),
                weekendTextStyle: const TextStyle(color: Colors.black),
                outsideTextStyle: TextStyle(color: Colors.grey.shade400),
                cellMargin: const EdgeInsets.all(4),
                cellPadding: EdgeInsets.zero,
              ),
              daysOfWeekVisible: false, // We have our custom weekday headers
              calendarFormat: CalendarFormat.month,
              availableCalendarFormats: const {CalendarFormat.month: 'Month'},
              calendarBuilders: CalendarBuilders(
                disabledBuilder: (context, day, focusedDay) {
                  return Center(
                    child: Text(
                      '${day.day}',
                      style: TextStyle(color: Colors.grey.shade300),
                    ),
                  );
                },
                defaultBuilder: (context, day, focusedDay) {
                  return Center(
                    child: Text(
                      '${day.day}',
                      style: const TextStyle(
                        fontSize: 16, 
                        color: Colors.black,
                      ),
                    ),
                  );
                },
                selectedBuilder: (context, day, focusedDay) {
                  return Center(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.blue.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${day.day}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                todayBuilder: (context, day, focusedDay) {
                  return Center(
                    child: Text(
                      '${day.day}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  );
                },
              ),
              rowHeight: 44,
            ),
            
            // Action buttons
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.grey,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: const Text('CANCEL'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                    onPressed: () {
                      if (_selectedDay != null) {
                        widget.onDateSelected(_selectedDay!);
                      }
                      Navigator.of(context).pop();
                    },
                    child: const Text('OK'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 
      'May', 'June', 'July', 'August', 
      'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
  
  String _getShortMonthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 
      'May', 'Jun', 'Jul', 'Aug', 
      'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }
}

// Helper function to show the calendar modal
Future<void> showCustomCalendar({
  required BuildContext context,
  required DateTime initialFocusedDay,
  DateTime? initialSelectedDay,
  required Function(DateTime) onDateSelected,
  bool allowPastDates = false,
}) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    backgroundColor: Colors.transparent,
    useSafeArea: true,
    builder: (context) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).pop(),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: GestureDetector(
          onTap: () {}, // Prevents taps inside calendar from closing
          child: CustomCalendar(
            initialFocusedDay: initialFocusedDay,
            initialSelectedDay: initialSelectedDay,
            onDateSelected: onDateSelected,
            allowPastDates: allowPastDates,
          ),
        ),
      ),
    ),
  );
} 