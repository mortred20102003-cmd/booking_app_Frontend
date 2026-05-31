import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class ImagePickerService {
  final ImagePicker _picker = ImagePicker();
  
  // Check if running on web
  bool get isWeb => identical(0, 0.0) ? false : true;
  
  // Pick multiple images (works on web and mobile)
  Future<List<File>> pickMultipleImages({int maxCount = 8}) async {
    try {
      List<File> images = [];
      
      if (isWeb) {
        // Web: Use file_picker
        final result = await FilePicker.platform.pickFiles(
          allowMultiple: true,
          type: FileType.image,
        );
        
        if (result != null && result.files.isNotEmpty) {
          for (var file in result.files.take(maxCount)) {
            if (file.bytes != null) {
              final tempFile = File(file.name);
              await tempFile.writeAsBytes(file.bytes!);
              print('Selected: ${file.name}, Size: ${file.size / 1024} KB');
              images.add(tempFile);
            }
          }
        }
      } else {
        // Mobile: Use image_picker
        final pickedFiles = await _picker.pickMultiImage();
        for (var file in pickedFiles.take(maxCount)) {
          images.add(File(file.path));
        }
      }
      
      print('Selected ${images.length} images');
      return images;
    } catch (e) {
      print('Error picking images: $e');
      return [];
    }
  }
  
  // Pick single image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      if (isWeb) {
        // Web: Use file_picker
        final result = await FilePicker.platform.pickFiles(
          type: FileType.image,
        );
        
        if (result != null && result.files.isNotEmpty) {
          final file = result.files.first;
          if (file.bytes != null) {
            final tempFile = File(file.name);
            await tempFile.writeAsBytes(file.bytes!);
            print('Selected: ${file.name}, Size: ${file.size / 1024} KB');
            return tempFile;
          }
        }
      } else {
        // Mobile: Use image_picker
        final XFile? image = await _picker.pickImage(
          source: ImageSource.gallery,
        );
        if (image != null) {
          return File(image.path);
        }
      }
      return null;
    } catch (e) {
      print('Error picking image: $e');
      return null;
    }
  }
  
  // Pick image from camera (mobile only)
  Future<File?> pickImageFromCamera() async {
    if (isWeb) {
      print('Camera not supported on web');
      return null;
    }
    
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
      );
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      print('Error taking photo: $e');
      return null;
    }
  }
}