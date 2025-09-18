import 'package:flutter/material.dart';
import 'form_widgets.dart';

class TimePickerField extends StatelessWidget {
  final TextEditingController controller;
  final TimeOfDay? selectedTime;
  final Function(TimeOfDay) onTimeSelected;
  final String label;
  final bool isRequired;
  final GlobalKey<FormFieldState>? fieldKey;

  const TimePickerField({
    Key? key,
    required this.controller,
    this.selectedTime,
    required this.onTimeSelected,
    required this.label,
    this.isRequired = true,
    this.fieldKey,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: FormWidgets.titleStyle,
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          key: fieldKey,
          controller: controller,
          readOnly: true,
          validator: isRequired ? (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please select a time';
            }
            return null;
          } : null,
          onTap: () async {
            final TimeOfDay? pickedTime = await showTimePicker(
              context: context,
              initialTime: selectedTime ?? TimeOfDay.now(),
              builder: (BuildContext context, Widget? child) {
                return Theme(
                  data: ThemeData.light().copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: Color(0xFF130160), // Purple color to match app theme
                      onPrimary: Colors.white,
                      surface: Color(0xFFFEF7FF), // Background color for time picker
                      onSurface: Color(0xFF130160), // Text color for time picker
                    ),
                    dialogBackgroundColor: const Color(0xFFFEF7FF), // Dialog background
                    timePickerTheme: TimePickerThemeData(
                      backgroundColor: const Color(0xFFFEF7FF),
                      hourMinuteShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      hourMinuteColor: const Color(0xFFF7F5FF), // Background for time input
                      hourMinuteTextColor: const Color(0xFF130160), // Text color for inputs
                      dayPeriodColor: const Color(0xFFF7F5FF), // Background for AM/PM
                      dayPeriodTextColor: const Color(0xFF130160), // Text color for AM/PM
                      dialBackgroundColor: const Color(0xFFF7F5FF), // Clock face background
                      dialHandColor: const Color(0xFF130160), // Clock hands
                      dialTextColor: MaterialStateColor.resolveWith((states) =>
                      states.contains(MaterialState.selected)
                          ? Colors.white  // Selected time number
                          : const Color(0xFF130160)), // Unselected time numbers
                    ),
                    textButtonTheme: TextButtonThemeData(
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF130160), // Button text colors
                      ),
                    ),
                  ),
                  child: child!,
                );
              },
            );

            if (pickedTime != null) {
              // Format time as HH:MM with AM/PM
              final hours = pickedTime.hourOfPeriod == 0 ? 12 : pickedTime.hourOfPeriod;
              final minutes = pickedTime.minute.toString().padLeft(2, '0');
              final period = pickedTime.period == DayPeriod.am ? 'AM' : 'PM';

              controller.text = '$hours:$minutes $period';
              onTimeSelected(pickedTime);
              // Only validate this specific field if it has a key
              final formFieldState = fieldKey?.currentState;
              if (formFieldState != null) {
                formFieldState.validate();
              }
            }
          },
          style: FormWidgets.inputTextStyle,
          decoration: InputDecoration(
            hintText: 'HH:MM',
            hintStyle: FormWidgets.hintStyle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFD2D5DA)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF9E9E9E)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF130160), width: 2),
            ),
            errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.red)),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: const Color(0xFFFEF7FF), // Updated to match other fields
            suffixIcon: const Icon(Icons.access_time, color: Color(0xFF130160)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            errorStyle: FormWidgets.errorTextStyle,
          ),
        ),
      ],
    );
  }
}

// Time range field that combines two time pickers with a dash between them
class WorkingTimeField extends StatelessWidget {
  final TextEditingController startTimeController;
  final TextEditingController endTimeController;
  final TimeOfDay? selectedStartTime;
  final TimeOfDay? selectedEndTime;
  final Function(TimeOfDay) onStartTimeSelected;
  final Function(TimeOfDay) onEndTimeSelected;
  final bool isRequired;
  final GlobalKey<FormFieldState>? startTimeFieldKey;
  final GlobalKey<FormFieldState>? endTimeFieldKey;

  const WorkingTimeField({
    Key? key,
    required this.startTimeController,
    required this.endTimeController,
    this.selectedStartTime,
    this.selectedEndTime,
    required this.onStartTimeSelected,
    required this.onEndTimeSelected,
    this.isRequired = true,
    this.startTimeFieldKey,
    this.endTimeFieldKey,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Working Time',
              style: FormWidgets.titleStyle,
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(color: Colors.red),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Start time field with custom header
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Smaller, lighter "Start Time" label
                  Text(
                    'Start Time',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF130160),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildTimeField(
                    context: context,
                    controller: startTimeController,
                    selectedTime: selectedStartTime,
                    onTimeSelected: onStartTimeSelected,
                    fieldKey: startTimeFieldKey,
                  ),
                ],
              ),
            ),

            // Separator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                '-',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF130160),
                ),
              ),
            ),

            // End time field with custom header
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Smaller, lighter "End Time" label
                  Text(
                    'End Time',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF130160),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildTimeField(
                    context: context,
                    controller: endTimeController,
                    selectedTime: selectedEndTime,
                    onTimeSelected: onEndTimeSelected,
                    fieldKey: endTimeFieldKey,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20), // Increased spacing between fields
      ],
    );
  }

  // Helper method to build just the time field without the label
  Widget _buildTimeField({
    required BuildContext context,
    required TextEditingController controller,
    required TimeOfDay? selectedTime,
    required Function(TimeOfDay) onTimeSelected,
    GlobalKey<FormFieldState>? fieldKey,
  }) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      readOnly: true,
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) {
          return 'Please select a time';
        }
        return null;
      },
      onTap: () async {
        final TimeOfDay? pickedTime = await showTimePicker(
          context: context,
          initialTime: selectedTime ?? TimeOfDay.now(),
          builder: (BuildContext context, Widget? child) {
            return Theme(
              data: ThemeData.light().copyWith(
                colorScheme: const ColorScheme.light(
                  primary: Color(0xFF130160), // Purple color to match app theme
                  onPrimary: Colors.white,
                  surface: Color(0xFFFEF7FF), // Background color for time picker
                  onSurface: Color(0xFF130160), // Text color for time picker
                ),
                dialogBackgroundColor: const Color(0xFFFEF7FF), // Dialog background
                timePickerTheme: TimePickerThemeData(
                  backgroundColor: const Color(0xFFFEF7FF),
                  hourMinuteShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  hourMinuteColor: const Color(0xFFF7F5FF), // Background for time input
                  hourMinuteTextColor: const Color(0xFF130160), // Text color for inputs
                  dayPeriodColor: const Color(0xFFF7F5FF), // Background for AM/PM
                  dayPeriodTextColor: const Color(0xFF130160), // Text color for AM/PM
                  dialBackgroundColor: const Color(0xFFF7F5FF), // Clock face background
                  dialHandColor: const Color(0xFF130160), // Clock hands
                  dialTextColor: MaterialStateColor.resolveWith((states) =>
                  states.contains(MaterialState.selected)
                      ? Colors.white  // Selected time number
                      : const Color(0xFF130160)), // Unselected time numbers
                ),
                textButtonTheme: TextButtonThemeData(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF130160), // Button text colors
                  ),
                ),
              ),
              child: child!,
            );
          },
        );

        if (pickedTime != null) {
          // Format time as HH:MM with AM/PM
          final hours = pickedTime.hourOfPeriod == 0 ? 12 : pickedTime.hourOfPeriod;
          final minutes = pickedTime.minute.toString().padLeft(2, '0');
          final period = pickedTime.period == DayPeriod.am ? 'AM' : 'PM';

          controller.text = '$hours:$minutes $period';
          onTimeSelected(pickedTime);
          // Only validate this specific field if it has a key
          final formFieldState = fieldKey?.currentState;
          if (formFieldState != null) {
            formFieldState.validate();
          }
        }
      },
      style: FormWidgets.inputTextStyle,
      decoration: InputDecoration(
        hintText: 'HH:MM',
        hintStyle: FormWidgets.hintStyle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD2D5DA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF9E9E9E)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF130160), width: 2),
        ),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.red)),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        filled: true,
        fillColor: const Color(0xFFFEF7FF), // Updated to match other fields
        suffixIcon: const Icon(Icons.access_time, color: Color(0xFF130160)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        errorStyle: FormWidgets.errorTextStyle,
      ),
    );
  }
}