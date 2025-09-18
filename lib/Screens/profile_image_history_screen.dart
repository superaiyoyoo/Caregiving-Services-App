import 'package:flutter/material.dart';
import 'dart:io';
import '../services/profile_image_history_service.dart';
import '../services/user_service.dart';
import 'package:intl/intl.dart';
import '../widgets/custom_calendar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/database_helper.dart';

class ProfileImageHistoryScreen extends StatefulWidget {
  const ProfileImageHistoryScreen({Key? key}) : super(key: key);

  @override
  State<ProfileImageHistoryScreen> createState() => _ProfileImageHistoryScreenState();
}

class _ProfileImageHistoryScreenState extends State<ProfileImageHistoryScreen> {
  final ProfileImageHistoryService _profileImageHistoryService = ProfileImageHistoryService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _imageHistory = [];
  List<Map<String, dynamic>> _filteredImageHistory = [];
  DateTime? _selectedFilterDate;

  @override
  void initState() {
    super.initState();
    _loadImageHistory();
  }

  Future<void> _loadImageHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final history = await _profileImageHistoryService.getProfileImageHistory();
      setState(() {
        _imageHistory = history;
        _filteredImageHistory = history;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading image history: $e');
      setState(() {
        _isLoading = false;
      });
      
      // Show error message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load image history: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  // Show calendar for date filtering
  void _showDateFilter() async {
    await showCustomCalendar(
      context: context,
      initialFocusedDay: _selectedFilterDate ?? DateTime.now(),
      initialSelectedDay: _selectedFilterDate,
      allowPastDates: true,
      onDateSelected: (selectedDate) {
        setState(() {
          _selectedFilterDate = selectedDate;
          _applyDateFilter(selectedDate);
        });
      },
    );
  }
  
  // Apply date filter to image history
  void _applyDateFilter(DateTime date) {
    // Format selected date to match the format in updated_at (YYYY-MM-DD)
    final selectedDateFormatted = "${date.year}-${_twoDigits(date.month)}-${_twoDigits(date.day)}";
    
    setState(() {
      _filteredImageHistory = _imageHistory.where((item) {
        final itemDate = item['updated_at'] as String;
        // Get only the date part (before the space)
        final itemDatePart = itemDate.split(' ')[0];
        return itemDatePart == selectedDateFormatted;
      }).toList();
    });
    
    // Show message if no images found for the selected date
    if (_filteredImageHistory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No images found for ${DateFormat('dd MMM yyyy').format(date)}'),
          action: SnackBarAction(
            label: 'Clear Filter',
            onPressed: _clearFilter,
          ),
        ),
      );
    }
  }
  
  // Helper method to ensure two digits for date/time components
  String _twoDigits(int n) {
    return n.toString().padLeft(2, '0');
  }
  
  // Clear active filter
  void _clearFilter() {
    setState(() {
      _selectedFilterDate = null;
      _filteredImageHistory = _imageHistory;
    });
  }

  // Show full screen image preview
  void _showImagePreview(Map<String, dynamic> item) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (BuildContext context) {
        final updatedAt = item['updated_at'] as String;
        final formattedDate = updatedAt;
        
        return Dialog(
          insetPadding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          child: Stack(
            children: [
              // Full screen image with interactive viewer
              Container(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 3.0,
                  child: Center(
                    child: _buildProfileImage(item),
                  ),
                ),
              ),
              
              // Timestamp overlay at top
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      formattedDate,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              
              // Close button
              Positioned(
                top: MediaQuery.of(context).padding.top + 10,
                right: 16,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFEF7FF),
      appBar: AppBar(
        title: const Text(
          'Profile Image History',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF130160),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Calendar filter icon
          IconButton(
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            onPressed: _showDateFilter,
            tooltip: 'Filter by date',
          ),
          // Show clear filter button if filter is active
          if (_selectedFilterDate != null)
            IconButton(
              icon: const Icon(Icons.filter_list_off, color: Colors.white),
              onPressed: _clearFilter,
              tooltip: 'Clear filter',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF130160)))
          : _buildContent(),
    );
  }
  
  Widget _buildContent() {
    // Show active filter indicator if filter is applied
    if (_selectedFilterDate != null) {
      return Column(
        children: [
          // Filter indicator
          Container(
            width: double.infinity,
            color: const Color(0xFF130160).withOpacity(0.1),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Row(
              children: [
                const Icon(
                  Icons.filter_list,
                  size: 18,
                  color: Color(0xFF130160),
                ),
                const SizedBox(width: 8),
                Text(
                  'Filtered by date: ${DateFormat('dd MMM yyyy').format(_selectedFilterDate!)}',
                  style: const TextStyle(
                    color: Color(0xFF130160),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: _clearFilter,
                  child: const Icon(
                    Icons.close,
                    size: 18,
                    color: Color(0xFF130160),
                  ),
                ),
              ],
            ),
          ),
          
          // Show filtered results or empty state
          Expanded(
            child: _filteredImageHistory.isEmpty
                ? _buildEmptyFilterState()
                : _buildHistoryList(_filteredImageHistory),
          ),
        ],
      );
    }
    
    // Show regular content when no filter is applied
    return _imageHistory.isEmpty
        ? _buildEmptyState()
        : _buildHistoryList(_imageHistory);
  }
  
  Widget _buildEmptyFilterState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.filter_alt_off,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No images found for this date',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Try selecting a different date\nor clear the filter',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _clearFilter,
              splashColor: Colors.white.withOpacity(0.1),
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: Ink(
                decoration: BoxDecoration(
                  color: const Color(0xFF130160),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF130160).withOpacity(0.3),
                      spreadRadius: 0,
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: const Text(
                  'CLEAR FILTER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          const Text(
            'No image history found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'When you change your profile image,\nthe history will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 24),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _loadImageHistory,
              splashColor: Colors.white.withOpacity(0.1),
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: Ink(
                decoration: BoxDecoration(
                  color: const Color(0xFF130160),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF130160).withOpacity(0.3),
                      spreadRadius: 0,
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: const Text(
                  'REFRESH',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList(List<Map<String, dynamic>> historyList) {
    // Debug print to see what fields are available in the first item
    if (historyList.isNotEmpty) {
      print('Image history item keys: ${historyList.first.keys.toList()}');
      print('Image history item: ${historyList.first}');
    }
    
    return RefreshIndicator(
      onRefresh: _loadImageHistory,
      color: const Color(0xFF130160),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: historyList.length,
        itemBuilder: (context, index) {
          final item = historyList[index];
          final updatedAt = item['updated_at'] as String;
          // Just display the date directly since it's already formatted in database
          final formattedDate = updatedAt;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            elevation: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image display with tap action
                GestureDetector(
                  onTap: () => _showImagePreview(item),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 200,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                          color: Colors.grey.shade200,
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(15),
                            topRight: Radius.circular(15),
                          ),
                          child: _buildProfileImage(item),
                        ),
                      ),
                      // Tap hint indicator
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.touch_app,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Metadata
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 16,
                            color: Color(0xFF130160),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formattedDate,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF130160),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Color(0xFF130160),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getImageIdentifier(item),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileImage(Map<String, dynamic> item) {
    // Try to display from local file first
    final String? imagePath = item['image_path'];
    final String? imageBase64 = item['image_base64'];
    
    if (imagePath != null && imagePath.isNotEmpty) {
      final file = File(imagePath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            // Fallback to base64 if file read fails
            if (imageBase64 != null && imageBase64.isNotEmpty) {
              return UserService.base64ToImage(imageBase64);
            }
            return _buildImageError();
          },
        );
      }
    }
    
    // If no file or file doesn't exist, try base64
    if (imageBase64 != null && imageBase64.isNotEmpty) {
      return UserService.base64ToImage(imageBase64);
    }
    
    // If all else fails, show placeholder
    return _buildImageError();
  }

  Widget _buildImageError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(
            Icons.broken_image,
            size: 36,
            color: Colors.grey,
          ),
          SizedBox(height: 8),
          Text(
            'Image not available',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  String _getImageIdentifier(Map<String, dynamic> item) {
    // Try different possible ID fields in order of preference
    if (item.containsKey('uuid') && item['uuid'] != null) {
      return 'Image ID: ${item['uuid']}';
    }
    
    if (item.containsKey('id') && item['id'] != null) {
      return 'Image ID: ${item['id']}';
    }
    
    // If no ID is found, generate a readable identifier from the timestamp
    if (item.containsKey('updated_at') && item['updated_at'] != null) {
      final timestamp = item['updated_at'].toString();
      // Extract date and time parts
      final parts = timestamp.split(' ');
      if (parts.length >= 2) {
        final datePart = parts[0];
        final timePart = parts[1].split('.')[0]; // Remove milliseconds if present
        return 'Image from $datePart at $timePart';
      }
      return 'Image from $timestamp';
    }
    
    // Fallback if no identifiable information is available
    return 'Image (No ID available)';
  }
} 