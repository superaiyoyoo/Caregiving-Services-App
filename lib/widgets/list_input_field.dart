import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'form_widgets.dart';

class ListInputField extends StatelessWidget {
  final String label;
  final String hintText;
  final TextEditingController controller;
  final List<String> entries;
  final int maxAllowedEntries;
  final Function(String) onAdd;
  final Function(int) onRemove;
  final bool useNumbersOnly;
  final String? formatter; // Optional formatter string (e.g., '{value} years old')

  const ListInputField({
    Key? key,
    required this.label,
    required this.hintText,
    required this.controller,
    required this.entries,
    required this.maxAllowedEntries,
    required this.onAdd,
    required this.onRemove,
    this.useNumbersOnly = false,
    this.formatter,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Check if we've reached the maximum number of entries
    bool reachedMaxEntries = entries.length >= maxAllowedEntries;

    // Only show error when exceeding the maximum (not when equal)
    bool showExceedError = entries.length > maxAllowedEntries;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label with required marker
        Row(
          children: [
            Text(
              label,
              style: FormWidgets.titleStyle,
            ),
            const Text(
              ' *',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Input field with add button
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Text field for entering the value
            Expanded(
              child: TextFormField(
                controller: controller,
                keyboardType: useNumbersOnly ? TextInputType.number : TextInputType.text,
                textInputAction: TextInputAction.done,
                inputFormatters: useNumbersOnly
                    ? [FilteringTextInputFormatter.digitsOnly]
                    : null,
                decoration: InputDecoration(
                  hintText: hintText,
                  hintStyle: FormWidgets.hintStyle,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFD2D5DA)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: showExceedError ? Colors.red : const Color(0xFF9E9E9E)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: showExceedError ? Colors.red : const Color(0xFF130160), width: 2),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFEF7FF),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  errorStyle: FormWidgets.errorTextStyle,
                ),
                style: FormWidgets.inputTextStyle,
                validator: (value) {
                  if (entries.isEmpty && (value == null || value.isEmpty)) {
                    return 'Please add at least one ${label.toLowerCase()}';
                  }
                  if (showExceedError) {
                    return 'Too many entries';
                  }
                  return null;
                },
                enabled: !reachedMaxEntries, // Disable input when max entries reached
                onChanged: (_) {
                  // Instantly remove error if valid
                  (Form.of(context)?.validate() ?? false);
                },
              ),
            ),

            // Add button
            Container(
              margin: const EdgeInsets.only(left: 8),
              child: ElevatedButton(
                onPressed: reachedMaxEntries ? null : () {
                  final value = controller.text.trim();
                  if (value.isNotEmpty) {
                    if (useNumbersOnly) {
                      // For numeric inputs, ensure we have numbers
                      final numericValue = value.replaceAll(RegExp(r'[^0-9]'), '');
                      if (numericValue.isNotEmpty) {
                        // Format if needed (e.g., "5 years old")
                        final formattedValue = formatter != null
                            ? formatter!.replaceAll('{value}', numericValue)
                            : numericValue;
                        onAdd(formattedValue);
                      }
                    } else {
                      // For text inputs, just add the value
                      onAdd(value);
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF130160),
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(12),
                  minimumSize: const Size(48, 48),
                  elevation: 2,
                  // Disable button when max entries reached
                  disabledBackgroundColor: Colors.grey,
                ),
                child: const Icon(Icons.add, color: Colors.white),
              ),
            ),
          ],
        ),

        // Warning message when max entries exceeded
        if (showExceedError)
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              'Maximum number of entries exceeded (${entries.length}/$maxAllowedEntries)',
              style: FormWidgets.errorTextStyle,
            ),
          ),

        // Display added entries as chips
        if (entries.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entries.asMap().entries.map((entry) {
              final index = entry.key;
              final text = entry.value;

              return Chip(
                label: Text(
                  text,
                  style: FormWidgets.inputTextStyle,
                ),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => onRemove(index),
                backgroundColor: Color(0xFFF7F5FF),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              );
            }).toList(),
          ),
        ],

        const SizedBox(height: 20),
      ],
    );
  }
} 