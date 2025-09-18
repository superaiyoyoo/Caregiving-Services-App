import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:typed_data';
import 'form_widgets.dart';

class ImageUploadWidget extends StatelessWidget {
  final List<File> selectedImages;
  final List<Uint8List> webImages;
  final Function(File) onImageAdded;
  final Function(Uint8List) onWebImageAdded;
  final Function(int) onImageRemoved;

  const ImageUploadWidget({
    Key? key,
    required this.selectedImages,
    required this.webImages,
    required this.onImageAdded,
    required this.onWebImageAdded,
    required this.onImageRemoved,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final ImagePicker picker = ImagePicker();
    final hasImages = (kIsWeb ? webImages : selectedImages).isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Relevant Supporting Images',
          style: FormWidgets.titleStyle,
        ),
        const SizedBox(height: 8),
        if (!hasImages)
          GestureDetector(
            onTap: () => _pickImage(picker),
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF7FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF9E9E9E)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    spreadRadius: 1,
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Color(0xFF130160),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add, size: 32, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'You can upload any relevant images',
                      style: FormWidgets.hintStyle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          SizedBox(
            height: 100,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  // Add Image Button
                  GestureDetector(
                    onTap: () => _pickImage(picker),
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF7FF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFF9E9E9E)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Color(0xFF130160),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.add, size: 24, color: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Add Image',
                            style: FormWidgets.hintStyle,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Display Selected Images
                  ...(kIsWeb ? webImages : selectedImages).asMap().entries.map((entry) {
                    final index = entry.key;
                    return Container(
                      margin: const EdgeInsets.only(left: 8),
                      child: Stack(
                        children: [
                          Container(
                            height: 100,
                            width: 100, // Fixed width
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF7FF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFF9E9E9E)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.1),
                                  spreadRadius: 1,
                                  blurRadius: 2,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: kIsWeb
                                  ? Image.memory(
                                webImages[index],
                                height: 100,
                                width: 100,
                                fit: BoxFit.cover,
                              )
                                  : Image.file(
                                selectedImages[index],
                                height: 100,
                                width: 100,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => onImageRemoved(index),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Color(0xFF130160).withOpacity(0.8),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  Future<void> _pickImage(ImagePicker picker) async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        onWebImageAdded(bytes);
      } else {
        onImageAdded(File(pickedFile.path));
      }
    }
  }
} 