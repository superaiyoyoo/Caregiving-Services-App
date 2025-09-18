import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/image_service.dart';
import '../services/application_service.dart';
import '../services/user_service.dart';

class JobDetailScreen extends StatefulWidget {
  final String title;
  final String category;
  final String timeType;
  final String location;
  final String date;
  final String children;
  final int salary;
  final bool isHourlySalary;
  final String? description;
  final List<String>? imagePaths;
  final bool showApplyButton;
  final String? workingTime;
  final String providerId;
  final String jobId;

  const JobDetailScreen({
    super.key,
    required this.title,
    required this.category,
    required this.timeType,
    required this.location,
    required this.date,
    required this.children,
    required this.salary,
    this.isHourlySalary = false,
    this.description,
    this.imagePaths,
    this.showApplyButton = true,
    this.workingTime,
    required this.providerId,
    required this.jobId,
  });

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  List<String> _processedImagePaths = [];
  bool _isLoading = true;

  final ApplicationService _applicationService = ApplicationService();
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    _processImages();
  }

  Future<void> _processImages() async {
    if (widget.imagePaths != null && widget.imagePaths!.isNotEmpty) {
      // No processing needed for base64 images - just use them directly
      _processedImagePaths = List<String>.from(widget.imagePaths!);
    }
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    const Color deepPurple = Color(0xFF130160);
    const Color tagColor = Color(0xFF454270);

    // Extract location parts
    final List<String> locationParts = widget.location.split(', ');
    final String area = locationParts.isNotEmpty ? locationParts[0] : '';
    final String city = locationParts.length > 1 ? locationParts[1] : widget.location;

    // Format date - extract only the date part for the tag
    final String formattedDate = _formatDate(widget.date);

    // Format children information
    final String childCount = _extractChildCount(widget.children);
    final String childAges = _extractChildAges(widget.children);

    // Determine salary text based on job type
    final String salaryText = widget.isHourlySalary
        ? "RM ${widget.salary.toString()}/Hour"
        : "RM ${widget.salary.toString()}/Month";
        
    // Determine number of people label based on category
    String numberOfPeopleLabel = "Number of People";
    if (widget.category == "Child Care") {
      numberOfPeopleLabel = "Number of Children";
    } else if (widget.category == "Pet Care") {
      numberOfPeopleLabel = "Number of Pets";
    } else if (widget.category == "Housekeeping") {
      numberOfPeopleLabel = "Number of Cleaners";
    }
    
    // Determine age/type label based on category
    String ageTypeLabel = "Age/Type";
    if (widget.category == "Child Care") {
      ageTypeLabel = "Age of Children";
    } else if (widget.category == "Pet Care") {
      ageTypeLabel = "Type of Pet";
    } else if (widget.category == "Housekeeping") {
      ageTypeLabel = "Duties";
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Main content - make everything scrollable
            Expanded(
              child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header with title and point form details
                        Container(
                          padding: const EdgeInsets.only(top: 20, bottom: 30, left: 24, right: 24),
                          color: deepPurple,
                          width: double.infinity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Back button and Details title in the same row
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => Navigator.pop(context),
                                    child: const Icon(
                                      Icons.arrow_back,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  const Text(
                                    'Details',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.left,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),

                              // Divider
                              Container(
                                height: 2, // Increased thickness
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withOpacity(0.05),
                                      spreadRadius: 1,
                                      blurRadius: 1,
                                    ),
                                  ],
                                ),
                                width: double.infinity,
                              ),
                              const SizedBox(height: 24),
                              
                              // Point form details in white text
                              _buildDetailPointWhite("Post Title", widget.title),
                              _buildDetailPointWhite("Job Category", widget.category),
                              _buildDetailPointWhite("Job Types", widget.timeType),
                              _buildDetailPointWhite("Location", "${city}, ${area}"),
                              _buildDetailPointWhite("Date", formattedDate),
                              if (widget.workingTime != null && widget.workingTime!.isNotEmpty)
                                _buildDetailPointWhite("Working Time", widget.workingTime!),
                              _buildDetailPointWhite("Salary", salaryText),
                              _buildDetailPointWhite(numberOfPeopleLabel, childCount),
                              
                              if (childAges.isNotEmpty)
                                _buildDetailPointWhite(ageTypeLabel, childAges),
                            ],
                          ),
                        ),

                        // Job description and images
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              // Job description section
                              Container(
                                width: double.infinity,
                                alignment: Alignment.topLeft,
                                child: const Text(
                                  "Descriptions",
                                  style: TextStyle(
                                    color: deepPurple,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.left,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                alignment: Alignment.topLeft,
                                child: Text(
                                  _getJobDescription(),
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 16,
                                    height: 1.5,
                                  ),
                                  textAlign: TextAlign.left,
                                ),
                              ),

                              // Images section - only show if there are images
                              if (_processedImagePaths.isNotEmpty) ...[
                                const SizedBox(height: 30),
                                Container(
                                  width: double.infinity,
                                  alignment: Alignment.topLeft,
                                  child: const Text(
                                    'Supporting Relevant Images',
                                    style: TextStyle(
                                      color: deepPurple,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.left,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildImageGrid(context, _processedImagePaths),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
            ),

            // Apply button - only show if showApplyButton is true
            if (widget.showApplyButton)
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: () async {
                      final success = await _applicationService.applyForJob(
                        jobId: widget.jobId, // Add this to your JobDetailScreen parameters
                        providerId: widget.providerId,
                      );

                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Application submitted successfully!')),
                        );
                        print('Job ID: ${widget.jobId}, Provider ID: ${widget.providerId}');
                        Navigator.pop(context);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Failed to submit application')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: deepPurple,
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
              ),
          ],
        ),
      ),
    );
  }

  // Helper method to build detail point
  Widget _buildDetailPoint(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "$label: ",
            style: const TextStyle(
              color: Color(0xFF130160),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build detail point with white text for the header
  Widget _buildDetailPointWhite(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bullet point
          const Text(
            "•   ",
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          // Label
          Text(
            "$label: ",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          // Value
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build the image grid
  Widget _buildImageGrid(BuildContext context, List<String> images) {
    // Define visible image count
    const int initialVisibleCount = 4;
    final int totalImages = images.length;
    final int visibleCount = totalImages > initialVisibleCount ? initialVisibleCount : totalImages;
    final int remainingCount = totalImages - visibleCount;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: [
        // Visible images
        ...List.generate(visibleCount, (index) {
          return GestureDetector(
            onTap: () {
              // Open full-screen image gallery
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => FullScreenImageView(
                    imagePaths: images,
                    initialIndex: index,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: _buildImageWidget(images[index]),
            ),
          );
        }),

        // "+X more" tile if needed
        if (remainingCount > 0)
          _buildMoreImagesTile(context, remainingCount, images, visibleCount),
      ],
    );
  }

  // Helper method to build image widget based on path type
  Widget _buildImageWidget(String imagePath) {
    // Log the first few characters to help with debugging
    print('Image path starts with: ${imagePath.length > 20 ? imagePath.substring(0, 20) : imagePath}...');

    if (imagePath.startsWith('http')) {
      print('Displaying as network image');
      // Use network image for Firebase/web URLs
      return Image.network(
        imagePath,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Colors.grey[300],
            child: Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('Error loading network image: $error');
          return Container(
            color: Colors.grey[300],
            child: const Center(
              child: Icon(
                Icons.broken_image,
                size: 40,
                color: Colors.grey,
              ),
            ),
          );
        },
      );
    } else if (ImageService.isBase64Image(imagePath)) {
      print('Displaying as base64 image');
      // Handle base64 encoded images
      try {
        final imageBytes = ImageService.base64ToBytes(imagePath);
        if (imageBytes.isEmpty) {
          print('Decoded base64 image is empty');
          return _buildErrorImageWidget();
        }

        return Image.memory(
          imageBytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            print('Error displaying memory image: $error');
            return _buildErrorImageWidget();
          },
        );
      } catch (e) {
        print('Error decoding base64 image: $e');
        return _buildErrorImageWidget();
      }
    } else {
      print('Attempting to display as file image');
      // Try to load a file from local path
      try {
        return Image.file(
          File(imagePath),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            print('Error loading file image: $error');
            // If file loading fails, show default image
            return _buildErrorImageWidget();
          },
        );
      } catch (e) {
        print('Error with file image: $e');
        // If there's any error, show default image
        return _buildErrorImageWidget();
      }
    }
  }

  // Helper method to build error image widget
  Widget _buildErrorImageWidget() {
    return Container(
      color: Colors.grey[300],
      child: const Center(
        child: Icon(
          Icons.broken_image,
          size: 40,
          color: Colors.grey,
        ),
      ),
    );
  }

  // Helper method to build the "+X more" tile
  Widget _buildMoreImagesTile(BuildContext context, int count, List<String> allImages, int visibleCount) {
    return GestureDetector(
      onTap: () {
        // Open full-screen image gallery starting at the first hidden image
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => FullScreenImageView(
              imagePaths: allImages,
              initialIndex: visibleCount,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            '+$count',
            style: const TextStyle(
              color: Colors.blueGrey,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center, // This one can stay centered as it's a counter
          ),
        ),
      ),
    );
  }

  String _formatDate(String date) {
    // Extract and format date from strings like "Saturday, 22 March 2025"
    if (date.contains(',')) {
      final parts = date.split(', ');
      if (parts.length > 1) {
        final dateParts = parts[1].split(' ');
        if (dateParts.length >= 3) {
          return "${dateParts[0]} ${dateParts[1]} ${dateParts[2]}";
        }
      }
    }
    return date;
  }

  String _extractChildCount(String children) {
    if (widget.category == "Child Care") {
      if (children.contains('Children') || children.contains('Child')) {
        return children.split(',')[0];
      }
    } else if (widget.category == "Pet Care") {
      if (children.contains('Pet')) {
        return children.split(',')[0];
      }
    } else if (widget.category == "Housekeeping") {
      if (children.contains('Cleaner')) {
        return children.split(',')[0];
      }
    }
    return children;
  }

  String _extractChildAges(String children) {
    // Try to extract ages or types from the children string
    if (children.contains(',')) {
      final parts = children.split(',');
      if (parts.length > 1) {
        if (widget.category == "Housekeeping") {
          // For housekeeping, return the duties part
          if (parts[1].trim().contains('General Cleaning') || 
              parts[1].trim().contains('Kitchen Care') || 
              parts[1].trim().contains('Bathroom Maintenance')) {
            return parts[1].trim();
          }
        }
        return parts[1].trim();
      }
    }
    return '';
  }

  // Return appropriate job description based on category
  String _getJobDescription() {
    // Default description if none provided
    if (widget.description == null || widget.description!.isEmpty) {
      return "I'm seeking a caring and responsible individual to supervise and engage children in a safe, fun environment. Experience with kids is preferred; CPR/first aid is a plus. Apply now!";
    }
    return widget.description!;
  }
}

// Full screen image viewer
class FullScreenImageView extends StatefulWidget {
  final List<String> imagePaths;
  final int initialIndex;

  const FullScreenImageView({
    Key? key,
    required this.imagePaths,
    required this.initialIndex,
  }) : super(key: key);

  @override
  State<FullScreenImageView> createState() => _FullScreenImageViewState();
}

class _FullScreenImageViewState extends State<FullScreenImageView> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          '${_currentIndex + 1}/${widget.imagePaths.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: GestureDetector(
        onTap: () {
          Navigator.pop(context);
        },
        child: PageView.builder(
          controller: _pageController,
          itemCount: widget.imagePaths.length,
          onPageChanged: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          itemBuilder: (context, index) {
            final imagePath = widget.imagePaths[index];
            return Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 3.0,
                child: _buildFullScreenImage(imagePath),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFullScreenImage(String imagePath) {
    // Log the first few characters to help with debugging
    print('Full screen image path starts with: ${imagePath.length > 20 ? imagePath.substring(0, 20) : imagePath}...');

    if (imagePath.startsWith('http')) {
      print('Displaying full screen as network image');
      // Use network image for Firebase/web URLs
      return Image.network(
        imagePath,
        fit: BoxFit.fitWidth,
        width: MediaQuery.of(context).size.width,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Colors.grey[800],
            child: Center(
              child: CircularProgressIndicator(
                color: Colors.white,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          print('Error loading full screen network image: $error');
          return _buildFullScreenErrorWidget();
        },
      );
    } else if (ImageService.isBase64Image(imagePath)) {
      print('Displaying full screen as base64 image');
      // Handle base64 encoded images
      try {
        final imageBytes = ImageService.base64ToBytes(imagePath);
        if (imageBytes.isEmpty) {
          print('Decoded full screen base64 image is empty');
          return _buildFullScreenErrorWidget();
        }

        return Image.memory(
          imageBytes,
          fit: BoxFit.fitWidth,
          width: MediaQuery.of(context).size.width,
          errorBuilder: (context, error, stackTrace) {
            print('Error displaying full screen memory image: $error');
            return _buildFullScreenErrorWidget();
          },
        );
      } catch (e) {
        print('Error decoding full screen base64 image: $e');
        return _buildFullScreenErrorWidget();
      }
    } else {
      print('Attempting to display full screen as file image');
      // Try to load a file from local path
      try {
        return Image.file(
          File(imagePath),
          fit: BoxFit.fitWidth,
          width: MediaQuery.of(context).size.width,
          errorBuilder: (context, error, stackTrace) {
            print('Error loading full screen file image: $error');
            return _buildFullScreenErrorWidget();
          },
        );
      } catch (e) {
        print('Error with full screen file image: $e');
        return _buildFullScreenErrorWidget();
      }
    }
  }

  // Helper method to build full screen error image widget
  Widget _buildFullScreenErrorWidget() {
    return Container(
      color: Colors.grey[800],
      child: const Center(
        child: Icon(
          Icons.broken_image,
          color: Colors.white,
          size: 50,
        ),
      ),
    );
  }
}