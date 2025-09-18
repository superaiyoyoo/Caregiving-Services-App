import 'package:flutter/material.dart';
import '../widgets/custom_calendar.dart';
import 'form_widgets.dart';

class DatePickerField extends StatelessWidget {
  final TextEditingController controller;
  final DateTime focusedDay;
  final DateTime? selectedDay;
  final Function(DateTime) onDateSelected;
  final bool allowPastDates;
  final GlobalKey<FormFieldState>? fieldKey;

  const DatePickerField({
    Key? key,
    required this.controller,
    required this.focusedDay,
    this.selectedDay,
    required this.onDateSelected,
    this.allowPastDates = false,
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
              'Date',
              style: FormWidgets.titleStyle,
            ),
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
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please select a date';
            }
            return null;
          },
          onTap: () async {
            await showCustomCalendar(
              context: context,
              initialFocusedDay: focusedDay,
              initialSelectedDay: selectedDay,
              allowPastDates: allowPastDates,
              onDateSelected: (selectedDay) {
                onDateSelected(selectedDay);
                // Only validate this specific field if it has an error
                if (fieldKey != null && fieldKey!.currentState != null) {
                  fieldKey!.currentState!.validate();
                }
              },
            );
          },
          style: FormWidgets.inputTextStyle,
          decoration: InputDecoration(
            hintText: 'DD / MM / YYYY',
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
            fillColor: const Color(0xFFFEF7FF),
            suffixIcon: const Icon(Icons.calendar_today, color: Color(0xFF130160)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            errorStyle: FormWidgets.errorTextStyle,
          ),
        ),
        const SizedBox(height: 20), // Increased spacing between fields
      ],
    );
  }
} 