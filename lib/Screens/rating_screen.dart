import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../theme/app_theme.dart';

class RatingScreen extends StatefulWidget {
  final String caregiverName;
  final String caregiverLocation;
  final String caregiverAge;
  final String? caregiverImage;
  final String amount;
  final String currentRating;
  final int currentReviewCount;
  final Function(double) onRatingSubmitted;

  const RatingScreen({
    Key? key,
    required this.caregiverName,
    required this.caregiverLocation,
    required this.caregiverAge,
    required this.amount,
    required this.currentRating,
    required this.currentReviewCount,
    required this.onRatingSubmitted,
    this.caregiverImage,
  }) : super(key: key);

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  double _selectedRating = 0.0;
  bool _isRatingSubmitted = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      elevation: 5,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: _isRatingSubmitted 
            ? _buildRatingConfirmation() 
            : _buildRatingForm(),
      ),
    );
  }

  Widget _buildRatingForm() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCaregiverInfo(),
        const SizedBox(height: 24),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            children: [
              Text(
                _selectedRating > 0 ? "${_selectedRating.toStringAsFixed(1)}" : "Rate your experience",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: AppTheme.mainFontColor,
                ),
              ),
              const SizedBox(height: 15),
              _buildStarRating(),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _selectedRating > 0 
                ? () {
                    widget.onRatingSubmitted(_selectedRating);
                    setState(() {
                      _isRatingSubmitted = true;
                    });
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.mainBtnColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor: Colors.grey[300],
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "SUBMIT RATING",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRatingConfirmation() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildCaregiverInfo(),
        const SizedBox(height: 20),
        // Text(
        //   "Paid Amount: RM ${widget.amount}",
        //   style: TextStyle(
        //     fontWeight: FontWeight.bold,
        //     fontSize: 16,
        //     color: AppTheme.mainFontColor,
        //   ),
        // ),
        // const SizedBox(height: 16),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            children: [
              Text(
                "${_selectedRating.toStringAsFixed(1)}",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  color: AppTheme.mainFontColor,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Thank you for rating",
                style: TextStyle(
                  color: AppTheme.greyFontColor,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: List.generate(5, (index) {
                  return _buildSingleStar(index + 1);
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.mainBtnColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "CLOSE",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCaregiverInfo() {
    return Row(
      children: [
        widget.caregiverImage != null
            ? ClipOval(
          child: SizedBox(
            width: 70,
            height: 70,
            child: UserService.base64ToImage(widget.caregiverImage),
          ),
        )
            : const Icon(Icons.person, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.caregiverName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppTheme.mainFontColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                "${widget.caregiverLocation} | ${widget.caregiverAge} yrs old",
                style: TextStyle(
                  color: AppTheme.greyFontColor,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.currentRating + " (${widget.currentReviewCount} reviews)",
                style: TextStyle(
                  color: AppTheme.greyFontColor,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStarRating() {
    return RatingBar(
      initialRating: _selectedRating,
      direction: Axis.horizontal,
      allowHalfRating: true,
      itemCount: 5,
      ratingWidget: RatingWidget(
        full: const Icon(Icons.star, color: Colors.amber),
        half: const Icon(Icons.star_half, color: Colors.amber),
        empty: const Icon(Icons.star_border, color: Colors.amber),
      ),
      itemSize: 40,
      onRatingUpdate: (rating) {
        setState(() {
          _selectedRating = rating;
        });
      },
    );
  }

  Widget _buildSingleStar(int position) {
    final difference = _selectedRating - position + 1;
    
    if (difference >= 0) {
      // Full star
      return Icon(Icons.star, color: Colors.amber, size: 35);
    } else if (difference > -1 && difference < 0) {
      // Half star
      return Icon(Icons.star_half, color: Colors.amber, size: 35);
    } else {
      // Empty star
      return Icon(Icons.star_border, color: Colors.amber, size: 35);
    }
  }
}

// Custom RatingBar widget for star ratings
class RatingBar extends StatelessWidget {
  final int itemCount;
  final double initialRating;
  final bool allowHalfRating;
  final RatingWidget ratingWidget;
  final Axis direction;
  final double itemSize;
  final Function(double) onRatingUpdate;

  const RatingBar({
    Key? key,
    required this.itemCount,
    required this.initialRating,
    required this.ratingWidget,
    required this.onRatingUpdate, 
    this.allowHalfRating = true,
    this.direction = Axis.horizontal,
    this.itemSize = 40,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Wrap(
      direction: direction,
      spacing: 8,
      children: List.generate(itemCount, (index) {
        return GestureDetector(
          onTap: () {
            onRatingUpdate(index + 1.0);
          },
          onHorizontalDragUpdate: (details) {
            final RenderBox box = context.findRenderObject() as RenderBox;
            final localPosition = box.globalToLocal(details.globalPosition);
            final rating = getRatingFromPosition(localPosition, box.size, itemCount, direction, allowHalfRating);
            
            if (rating != initialRating) {
              onRatingUpdate(rating);
            }
          },
          child: _buildRatingStar(index + 1),
        );
      }),
    );
  }

  Widget _buildRatingStar(int position) {
    if (initialRating >= position) {
      return ratingWidget.full;
    } else if (initialRating >= position - 0.5 && allowHalfRating) {
      return ratingWidget.half;
    } else {
      return ratingWidget.empty;
    }
  }

  double getRatingFromPosition(Offset position, Size size, int itemCount, Axis direction, bool allowHalfRating) {
    final itemWidth = direction == Axis.horizontal 
        ? size.width / itemCount
        : size.width;
    
    final x = position.dx;
    int index = (x / itemWidth).floor();
    index = index.clamp(0, itemCount - 1);
    
    double localX = x - (index * itemWidth);
    double rating = index + 1.0;
    
    if (allowHalfRating) {
      if (localX < itemWidth / 2) {
        rating -= 0.5;
      }
    }
    
    return rating.clamp(0.0, itemCount.toDouble());
  }
}

class RatingWidget {
  final Widget full;
  final Widget half;
  final Widget empty;

  const RatingWidget({
    required this.full,
    required this.half,
    required this.empty,
  });
}

// Helper function to show the rating dialog
void showRatingDialog({
  required BuildContext context,
  required String caregiverName,
  required String caregiverLocation,
  String? caregiverImage,
  required String caregiverAge,
  required String amount,
  required String currentRating,
  required int currentReviewCount,
  required Function(double) onRatingSubmitted,
}) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return RatingScreen(
        caregiverName: caregiverName,
        caregiverLocation: caregiverLocation,
        caregiverAge: caregiverAge,
        amount: amount,
        currentRating: currentRating,
        currentReviewCount: currentReviewCount,
        onRatingSubmitted: onRatingSubmitted,
        caregiverImage: caregiverImage,
      );
    },
  );
} 