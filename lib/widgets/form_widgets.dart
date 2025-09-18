import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FormWidgets {
  // Common text styles for form fields
  static TextStyle hintStyle = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: Color(0xFF8F92A1),
  );

  static TextStyle titleStyle = const TextStyle(
    fontWeight: FontWeight.bold,
    fontSize: 16,
    color: Color(0xFF130160),
  );

  static TextStyle inputTextStyle = const TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: Color(0xFF130160),
  );

  static TextStyle errorTextStyle = TextStyle(
    color: Colors.red.shade700,
    fontWeight: FontWeight.w500,
    fontSize: 13,
  );

  // Required text field widget
  static Widget buildRequiredTextField(
      BuildContext context,
      String label,
      String hint, {
        TextEditingController? controller,
        Key? fieldKey,
        TextInputType keyboardType = TextInputType.text,
        Function()? onChanged,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: titleStyle,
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
          keyboardType: keyboardType,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'This field is required';
            }
            return null;
          },
          onChanged: (val) {
            if (fieldKey != null && (fieldKey as GlobalKey<FormFieldState>).currentState != null) {
              (fieldKey as GlobalKey<FormFieldState>).currentState!.validate();
            }
            if (onChanged != null) {
              onChanged();
            }
          },
          style: inputTextStyle,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: hintStyle,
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
              borderSide: const BorderSide(color: Colors.red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red, width: 2),
            ),
            filled: true,
            fillColor: const Color(0xFFFEF7FF),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            errorStyle: errorTextStyle,
          ),
        ),
        const SizedBox(height: 20), // Increased spacing between fields
      ],
    );
  }

  // Dropdown widget
  static Widget buildDropdown(
      BuildContext context,
      String label,
      String? value,
      List<String> items,
      Function(String?) onChanged,
      String imagePath, {
        required GlobalKey<FormFieldState> fieldKey,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: titleStyle),
            const Text(' *', style: TextStyle(color: Colors.red)),
          ],
        ),
        const SizedBox(height: 8),
        FormField<String>(
          key: fieldKey,
          initialValue: value,
          validator: (val) {
            if (val == null || val.isEmpty) {
              return 'Please select $label'.toLowerCase();
            }
            return null;
          },
          builder: (FormFieldState<String> state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF7FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: state.hasError ? Colors.red : const Color(0xFF9E9E9E)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.1),
                        spreadRadius: 1,
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: state.value,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF130160)),
                      iconSize: 24,
                      elevation: 16,
                      hint: Row(
                        children: [
                          Image.asset(imagePath, width: 20, height: 20),
                          const SizedBox(width: 10),
                          Text(
                            'Select $label',
                            style: hintStyle,
                          ),
                        ],
                      ),
                      selectedItemBuilder: (BuildContext context) {
                        return items.map((String item) {
                          return Row(
                            children: [
                              Image.asset(imagePath, width: 20, height: 20),
                              const SizedBox(width: 10),
                              Text(
                                item,
                                style: inputTextStyle,
                              ),
                            ],
                          );
                        }).toList();
                      },
                      items: items.map((String item) {
                        return DropdownMenuItem<String>(
                          value: item,
                          child: Row(
                            children: [
                              Image.asset(imagePath, width: 20, height: 20),
                              const SizedBox(width: 10),
                              Text(
                                item,
                                style: inputTextStyle,
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        onChanged(val);
                        state.didChange(val);
                        // Only validate if this field has an error
                        if (state.hasError) {
                          state.validate(); 
                        }
                      },
                      dropdownColor: const Color(0xFFFEF7FF),
                    ),
                  ),
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.only(left: 12, top: 8),
                    child: Text(
                      state.errorText!,
                      style: errorTextStyle,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20), // Increased spacing between fields
      ],
    );
  }

  // Description field
  static Widget buildDescriptionField(
      BuildContext context,
      TextEditingController controller,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Descriptions',
          style: titleStyle,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: 4,
          style: inputTextStyle,
          decoration: InputDecoration(
            hintText: 'Write the description of your post here',
            hintStyle: hintStyle,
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
            filled: true,
            fillColor: const Color(0xFFFEF7FF),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        const SizedBox(height: 20), // Increased spacing
      ],
    );
  }

  // Salary field with RM prefix
  static Widget buildSalaryField(
      BuildContext context,
      TextEditingController controller,
      GlobalKey<FormFieldState> salaryFieldKey,
      bool hasError,
      bool isHourlySalary,
      Function(String) onChanged,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Salary',
              style: titleStyle,
            ),
            const Text(
              ' *',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5FF),
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                border: Border.all(
                  color: hasError ? Colors.red : const Color(0xFF9E9E9E),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: const Text(
                'RM',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Color(0xFF130160),
                ),
              ),
            ),
            const SizedBox(width: 2), // Reduced horizontal gap
            Expanded(
              child: TextFormField(
                key: salaryFieldKey,
                controller: controller,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'This field is required';
                  }
                  if (int.tryParse(value.trim()) == null) {
                    return 'Please enter a valid number for salary';
                  }
                  return null;
                },
                onChanged: (val) {
                  onChanged(val);
                  if (salaryFieldKey.currentState != null) {
                    salaryFieldKey.currentState!.validate();
                  }
                },
                style: inputTextStyle,
                decoration: InputDecoration(
                  hintText: isHourlySalary ? 'Hourly Rate (MYR)' : 'Monthly Salary (MYR)',
                  hintStyle: hintStyle,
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
                    borderSide: const BorderSide(color: Colors.red),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Colors.red, width: 2),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFEF7FF),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  errorStyle: errorTextStyle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20), // Increased spacing
      ],
    );
  }
} 