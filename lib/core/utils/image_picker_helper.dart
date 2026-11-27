import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

enum ImagePickerSource { camera, gallery }

class ImagePickerHelper {
  static final ImagePicker _picker = ImagePicker();

  /// Displays a modern bottom sheet for the user to choose between Camera and Device Storage.
  /// If [allowPdf] is true, selecting device storage allows picking PDF files as well as images.
  /// Returns the selected [File] or null if cancelled.
  static Future<File?> pickImage({
    required BuildContext context,
    String title = 'Upload Document / Image',
    String subtitle = 'Choose an option to upload your document',
    bool allowPdf = false,
    int imageQuality = 80,
  }) async {
    final ImagePickerSource? source = await showSourceBottomSheet(
      context: context,
      title: title,
      subtitle: subtitle,
      allowPdf: allowPdf,
    );

    if (source == null) return null;

    try {
      if (source == ImagePickerSource.camera) {
        final XFile? photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: imageQuality,
        );
        if (photo != null) {
          return File(photo.path);
        }
      } else {
        if (allowPdf) {
          final FilePickerResult? result = await FilePicker.platform.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
          );
          if (result != null && result.files.single.path != null) {
            return File(result.files.single.path!);
          }
        } else {
          final XFile? image = await _picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: imageQuality,
          );
          if (image != null) {
            return File(image.path);
          }
        }
      }
    } catch (e) {
      debugPrint('Error picking image: $e');
    }

    return null;
  }

  /// Displays a modern bottom sheet to pick multiple images.
  /// If Camera is chosen, a single photo is taken and returned in the list.
  /// If Device Storage is chosen, multi-select is enabled.
  static Future<List<File>> pickMultipleImages({
    required BuildContext context,
    String title = 'Upload Images',
    String subtitle = 'Take a photo or choose from gallery',
    int imageQuality = 80,
  }) async {
    final ImagePickerSource? source = await showSourceBottomSheet(
      context: context,
      title: title,
      subtitle: subtitle,
      allowPdf: false,
    );

    if (source == null) return [];

    try {
      if (source == ImagePickerSource.camera) {
        final XFile? photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: imageQuality,
        );
        if (photo != null) {
          return [File(photo.path)];
        }
      } else {
        final List<XFile> images = await _picker.pickMultiImage(
          imageQuality: imageQuality,
        );
        if (images.isNotEmpty) {
          return images.map((img) => File(img.path)).toList();
        }
      }
    } catch (e) {
      debugPrint('Error picking multiple images: $e');
    }

    return [];
  }

  /// Displays the interactive modal bottom sheet to choose Camera or Storage.
  static Future<ImagePickerSource?> showSourceBottomSheet({
    required BuildContext context,
    String title = 'Select Source',
    String subtitle = 'Take a photo or select from device',
    bool allowPdf = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    return showModalBottomSheet<ImagePickerSource>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.4 : 0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top Handle Bar
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12, bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // Title & Subtitle
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.montserrat(
                          fontSize: 12,
                          color: isDark ? Colors.white60 : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Options Row
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      // Camera Option
                      Expanded(
                        child: _buildOptionTile(
                          context: sheetContext,
                          icon: Icons.camera_alt_rounded,
                          title: 'Camera',
                          subtitle: 'Take picture directly',
                          color: Colors.blue.shade600,
                          isDark: isDark,
                          onTap: () => Navigator.pop(sheetContext, ImagePickerSource.camera),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Storage Option
                      Expanded(
                        child: _buildOptionTile(
                          context: sheetContext,
                          icon: allowPdf
                              ? Icons.folder_open_rounded
                              : Icons.photo_library_rounded,
                          title: allowPdf ? 'Storage / Files' : 'Gallery',
                          subtitle: allowPdf
                              ? 'Images or PDF files'
                              : 'Select from photos',
                          color: Colors.orange.shade700,
                          isDark: isDark,
                          onTap: () => Navigator.pop(sheetContext, ImagePickerSource.gallery),
                        ),
                      ),
                    ],
                  ),
                ),

                // Cancel Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => Navigator.pop(sheetContext, null),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.montserrat(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white60 : Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildOptionTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.04) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.grey.shade200,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: GoogleFonts.montserrat(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.montserrat(
                fontSize: 10,
                color: isDark ? Colors.white54 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
