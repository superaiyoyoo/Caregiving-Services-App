import 'package:flutter/material.dart';

class FilterScreen extends StatefulWidget {
  const FilterScreen({Key? key}) : super(key: key);

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  // Job Category selections
  bool childCareSelected = true;
  bool petCareSelected = false;
  bool housekeepingSelected = false;

  // Job Type selection
  String? selectedJobType;

  // Location selection
  String? selectedLocation = 'Any';

  // Salary range
  RangeValues monthlyRange = const RangeValues(1000, 5000);
  RangeValues hourlyRange = const RangeValues(20, 100);

  // Text controllers for salary input
  final TextEditingController _minMonthlySalaryController = TextEditingController(text: "1000");
  final TextEditingController _maxMonthlySalaryController = TextEditingController(text: "5000");
  final TextEditingController _minHourlySalaryController = TextEditingController(text: "20");
  final TextEditingController _maxHourlySalaryController = TextEditingController(text: "100");

  // Filter parameters to return
  Map<String, dynamic> filterParams = {};

  // Rating section
  bool rating10to20Selected = false;
  bool rating21to35Selected = false;
  bool rating35to45Selected = false;
  bool ratingAbove45Selected = false;

  @override
  void initState() {
    super.initState();

    // Add listeners to update sliders when text changes
    _minMonthlySalaryController.addListener(_updateMonthlyRangeFromText);
    _maxMonthlySalaryController.addListener(_updateMonthlyRangeFromText);
    _minHourlySalaryController.addListener(_updateHourlyRangeFromText);
    _maxHourlySalaryController.addListener(_updateHourlyRangeFromText);
  }

  @override
  void dispose() {
    // Dispose controllers
    _minMonthlySalaryController.dispose();
    _maxMonthlySalaryController.dispose();
    _minHourlySalaryController.dispose();
    _maxHourlySalaryController.dispose();
    super.dispose();
  }

  // Update monthly range from text fields
  void _updateMonthlyRangeFromText() {
    if (_minMonthlySalaryController.text.isEmpty || _maxMonthlySalaryController.text.isEmpty) {
      return;
    }

    try {
      double min = double.parse(_minMonthlySalaryController.text);
      double max = double.parse(_maxMonthlySalaryController.text);

      // Ensure min <= max
      if (min > max) {
        max = min;
        _maxMonthlySalaryController.text = min.toInt().toString();
      }

      // Ensure values are within range
      min = min.clamp(1, 10000).toDouble();
      max = max.clamp(1, 10000).toDouble();

      setState(() {
        monthlyRange = RangeValues(min, max);
      });
    } catch (e) {
      // Handle parsing errors
      print('Error parsing salary values: $e');
    }
  }

  // Update hourly range from text fields
  void _updateHourlyRangeFromText() {
    if (_minHourlySalaryController.text.isEmpty || _maxHourlySalaryController.text.isEmpty) {
      return;
    }

    try {
      double min = double.parse(_minHourlySalaryController.text);
      double max = double.parse(_maxHourlySalaryController.text);

      // Ensure min <= max
      if (min > max) {
        max = min;
        _maxHourlySalaryController.text = min.toInt().toString();
      }

      // Ensure values are within range
      min = min.clamp(1, 1000).toDouble();
      max = max.clamp(1, 1000).toDouble();

      setState(() {
        hourlyRange = RangeValues(min, max);
      });
    } catch (e) {
      // Handle parsing errors
      print('Error parsing salary values: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryColor = Color(0xFF130160);
    const Color orangeColor = Color(0xFFFFA726);
    const Color lightOrangeBackground = Color(0xFFFFF1E6);

    // Determine which salary inputs should be enabled based on job type
    bool showMonthlySalary = selectedJobType == "Full time";
    bool showHourlySalary = selectedJobType == "Part time" || selectedJobType == "One Time";

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.grey[50],
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Filter',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Job Category
              const Text(
                'Job Category',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 20),

              // Child Care checkbox
              _buildCheckbox(
                title: 'Child Care',
                isSelected: childCareSelected,
                onChanged: (value) {
                  setState(() {
                    childCareSelected = value!;
                  });
                },
              ),

              const SizedBox(height: 15),

              // Pet Care checkbox
              _buildCheckbox(
                title: 'Pet Care',
                isSelected: petCareSelected,
                onChanged: (value) {
                  setState(() {
                    petCareSelected = value!;
                  });
                },
              ),

              const SizedBox(height: 15),

              // Housekeeping checkbox
              _buildCheckbox(
                title: 'Housekeeping',
                isSelected: housekeepingSelected,
                onChanged: (value) {
                  setState(() {
                    housekeepingSelected = value!;
                  });
                },
              ),

              const Divider(height: 40),

              // Location
              const Text(
                'Location',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 20),

              // Location dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: selectedLocation,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down),
                    items: <String>['Any', 'KL', 'Johor Bahru', 'Penang', 'Sabah', 'Sarawak']
                        .map<DropdownMenuItem<String>>((String value) {
                      return DropdownMenuItem<String>(
                        value: value,
                        child: Text(value == 'Any' ? 'Any Location' : value),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedLocation = newValue;
                      });
                    },
                  ),
                ),
              ),

              const Divider(height: 40),

              // Job Type
              const Text(
                'Job Type',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 20),

              // Job type selection row
              Row(
                children: [
                  _buildSelectionButton(
                    text: 'Full time',
                    isSelected: selectedJobType == 'Full time',
                    onTap: () {
                      setState(() {
                        selectedJobType = selectedJobType == 'Full time' ? null : 'Full time';
                      });
                    },
                  ),
                  const SizedBox(width: 10),
                  _buildSelectionButton(
                    text: 'Part time',
                    isSelected: selectedJobType == 'Part time',
                    onTap: () {
                      setState(() {
                        selectedJobType = selectedJobType == 'Part time' ? null : 'Part time';
                      });
                    },
                  ),
                  const SizedBox(width: 10),
                  _buildSelectionButton(
                    text: 'One Time',
                    isSelected: selectedJobType == 'One Time',
                    onTap: () {
                      setState(() {
                        selectedJobType = selectedJobType == 'One Time' ? null : 'One Time';
                      });
                    },
                  ),
                ],
              ),

              const Divider(height: 40),

              // Salary
              const Text(
                'Salary',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 25),

              // Monthly Salary Range - only shown if Full time is selected
              if (showMonthlySalary && selectedJobType != null) ...[
                const Text(
                  'Monthly Salary Range',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 15),

                // Input fields for min and max monthly salary
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minMonthlySalaryController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Min',
                          prefixText: 'RM ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: _maxMonthlySalaryController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Max',
                          prefixText: 'RM ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: orangeColor,
                    inactiveTrackColor: Colors.grey[300],
                    thumbColor: Colors.white,
                    thumbShape: _CustomThumbShape(),
                    overlayColor: orangeColor.withOpacity(0.1),
                    valueIndicatorColor: orangeColor,
                    valueIndicatorTextStyle: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  child: Column(
                    children: [
                      RangeSlider(
                        values: monthlyRange,
                        min: 1,
                        max: 10000,
                        divisions: 100,
                        labels: RangeLabels(
                          "RM ${monthlyRange.start.toInt()}",
                          "RM ${monthlyRange.end.toInt()}",
                        ),
                        onChanged: (RangeValues values) {
                          setState(() {
                            monthlyRange = values;
                            // Update text fields
                            _minMonthlySalaryController.text = values.start.toInt().toString();
                            _maxMonthlySalaryController.text = values.end.toInt().toString();
                          });
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'RM ${monthlyRange.start.toInt()}/Month',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              'RM ${monthlyRange.end.toInt()}/Month',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Hourly Salary Range - only shown if Part time or One Time is selected
              if (showHourlySalary && selectedJobType != null) ...[
                const Text(
                  'Hourly Salary Range',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 15),

                // Input fields for min and max hourly salary
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minHourlySalaryController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Min',
                          prefixText: 'RM ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: TextField(
                        controller: _maxHourlySalaryController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Max',
                          prefixText: 'RM ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: orangeColor,
                    inactiveTrackColor: Colors.grey[300],
                    thumbColor: Colors.white,
                    thumbShape: _CustomThumbShape(),
                    overlayColor: orangeColor.withOpacity(0.1),
                    valueIndicatorColor: orangeColor,
                    valueIndicatorTextStyle: const TextStyle(
                      color: Colors.white,
                    ),
                  ),
                  child: Column(
                    children: [
                      RangeSlider(
                        values: hourlyRange,
                        min: 1,
                        max: 1000,
                        divisions: 100,
                        labels: RangeLabels(
                          "RM ${hourlyRange.start.toInt()}",
                          "RM ${hourlyRange.end.toInt()}",
                        ),
                        onChanged: (RangeValues values) {
                          setState(() {
                            hourlyRange = values;
                            // Update text fields
                            _minHourlySalaryController.text = values.start.toInt().toString();
                            _maxHourlySalaryController.text = values.end.toInt().toString();
                          });
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'RM ${hourlyRange.start.toInt()}/Hour',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              'RM ${hourlyRange.end.toInt()}/Hour',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 40),



              const SizedBox(height: 40),

              // Apply button
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: () {
                    // Collect all filter parameters
                    Map<String, dynamic> filterResults = {
                      'jobCategories': {
                        'childCare': childCareSelected,
                        'petCare': petCareSelected,
                        'housekeeping': housekeepingSelected,
                      },
                    };

                    // Only include location if not 'Any'
                    if (selectedLocation != null && selectedLocation != 'Any') {
                      filterResults['location'] = selectedLocation;
                    }
                    // Only include job type if selected
                    if (selectedJobType != null) {
                      filterResults['jobType'] = selectedJobType;
                    }
                    // Only include relevant salary range based on job type
                    if (showMonthlySalary && selectedJobType != null) {
                      filterResults['monthlySalary'] = {
                        'min': monthlyRange.start.toInt(),
                        'max': monthlyRange.end.toInt(),
                      };
                    }
                    if (showHourlySalary && selectedJobType != null) {
                      filterResults['hourlySalary'] = {
                        'min': hourlyRange.start.toInt(),
                        'max': hourlyRange.end.toInt(),
                      };
                    }
                    // Add rating filters if any are selected
                    if (rating10to20Selected || rating21to35Selected ||
                        rating35to45Selected || ratingAbove45Selected) {
                      filterResults['rating'] = {
                        'rating10to20': rating10to20Selected,
                        'rating21to35': rating21to35Selected,
                        'rating35to45': rating35to45Selected,
                        'ratingAbove45': ratingAbove45Selected,
                      };
                    }
                    // Return to the previous screen with filter results
                    Navigator.pop(context, filterResults);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'APPLY',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckbox({
    required String title,
    required bool isSelected,
    required ValueChanged<bool?> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: Checkbox(
            value: isSelected,
            onChanged: onChanged,
            activeColor: const Color(0xFFFFA726),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(width: 15),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildSelectionButton({
    required String text,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFFF1E6) : Colors.grey[200],
            borderRadius: BorderRadius.circular(15),
            border: isSelected
                ? Border.all(color: const Color(0xFFFFA726))
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              color: isSelected ? const Color(0xFF130160) : Colors.grey[700],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRatingFilterButton({
    required String text,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF1E6) : Colors.grey[200],
          borderRadius: BorderRadius.circular(15),
          border: isSelected
              ? Border.all(color: const Color(0xFFFFA726))
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          text,
          style: TextStyle(
            color: isSelected ? const Color(0xFF130160) : Colors.grey[700],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _CustomThumbShape extends SliderComponentShape {
  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return const Size(24, 24);
  }

  @override
  void paint(
      PaintingContext context,
      Offset center, {
        required Animation<double> activationAnimation,
        required Animation<double> enableAnimation,
        required bool isDiscrete,
        required TextPainter labelPainter,
        required RenderBox parentBox,
        required SliderThemeData sliderTheme,
        required TextDirection textDirection,
        required double value,
        required double textScaleFactor,
        required Size sizeWithOverflow,
      }) {
    final Canvas canvas = context.canvas;

    final Paint outerCirclePaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final Paint innerCirclePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, 12, outerCirclePaint);
    canvas.drawCircle(center, 10, innerCirclePaint);
  }
}