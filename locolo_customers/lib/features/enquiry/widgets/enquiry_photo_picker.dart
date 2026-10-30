import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/l10n_scope.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';

class EnquiryPhotoPicker extends StatelessWidget {
  const EnquiryPhotoPicker({
    super.key,
    required this.photoPath,
    required this.isPicking,
    required this.onPickFromGallery,
    required this.onPickFromCamera,
    required this.onRemove,
  });

  final String? photoPath;
  final bool isPicking;
  final VoidCallback onPickFromGallery;
  final VoidCallback onPickFromCamera;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final hasPhoto = photoPath != null && photoPath!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          s.productPhotoLabel,
          style: AppTheme.body(
            size: 14,
            color: AppColors.textDark,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          s.clearPhotoHelpsMatchHint,
          style: AppTheme.body(size: 12, height: 1.35),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 16,
              color: AppColors.primaryPurple.withValues(alpha: 0.85),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.enquiryPhotoPermissionHint,
                style: AppTheme.body(
                  size: 11.5,
                  height: 1.35,
                  color: AppColors.textGray,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 16 / 11,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: hasPhoto ? AppSurfaces.softLift : null,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: isPicking ? null : onPickFromGallery,
                borderRadius: BorderRadius.circular(24),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: AppColors.white,
                    border: Border.all(
                      color: hasPhoto
                          ? AppColors.primaryPurple.withValues(alpha: 0.12)
                          : AppColors.neonPurple.withValues(alpha: 0.35),
                      width: hasPhoto ? 1 : 1.4,
                    ),
                    gradient: hasPhoto
                        ? null
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFF7FBFF),
                              Color(0xFFE8F4FF),
                              Color(0xFFE8F8FF),
                            ],
                          ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasPhoto)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Image.file(
                            File(photoPath!),
                            cacheWidth: 400,
                            cacheHeight: 400,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: AppSurfaces.softLiftRound,
                              ),
                              child: const Icon(
                                Icons.add_a_photo_outlined,
                                size: 28,
                                color: AppColors.primaryPurple,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              s.addAProductPhoto,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textDark,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.requiredJpgOrPng,
                              style: AppTheme.body(size: 11.5),
                            ),
                          ],
                        ),
                      if (isPicking)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                            ),
                          ),
                        ),
                      if (hasPhoto && !isPicking)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: const CircleBorder(),
                            child: InkWell(
                              onTap: onRemove,
                              customBorder: const CircleBorder(),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: AppColors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _PhotoActionButton(
                icon: Icons.photo_library_outlined,
                label: s.gallery,
                onTap: isPicking ? null : onPickFromGallery,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PhotoActionButton(
                icon: Icons.photo_camera_outlined,
                label: s.camera,
                onTap: isPicking ? null : onPickFromCamera,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PhotoActionButton extends StatelessWidget {
  const _PhotoActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2EBF3)),
          boxShadow: AppSurfaces.softLift,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppColors.primaryPurple),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTheme.body(
                size: 13,
                color: AppColors.textDark,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> pickEnquiryPhoto(ImagePicker picker, ImageSource source) async {
  try {
    final file = await picker.pickImage(
      source: source,
      imageQuality: 82,
      maxWidth: 1600,
    );
    return file?.path;
  } on PlatformException catch (error) {
    throw EnquiryPhotoPickException(
      enquiryPhotoPickErrorMessage(error, source),
    );
  }
}

/// User-facing message when camera/gallery permission or picker fails.
class EnquiryPhotoPickException implements Exception {
  EnquiryPhotoPickException(this.message);

  final String message;

  @override
  String toString() => message;
}

String enquiryPhotoPickErrorMessage(
  PlatformException error,
  ImageSource source,
) {
  final s = AppStrings(LocaleController.instance.language);
  final code = error.code.toLowerCase();
  final details = (error.message ?? '').toLowerCase();
  final combined = '$code $details';

  if (combined.contains('camera_access_denied') ||
      combined.contains('camera permission') ||
      (source == ImageSource.camera &&
          (combined.contains('denied') || combined.contains('permission')))) {
    return s.cameraPermissionDeniedHint;
  }

  if (combined.contains('photo_access_denied') ||
      combined.contains('photos_access_denied') ||
      combined.contains('photo library') ||
      (source == ImageSource.gallery &&
          (combined.contains('denied') || combined.contains('permission')))) {
    return s.photoAccessDeniedHint;
  }

  if (combined.contains('no_available_camera') ||
      combined.contains('camera_unavailable')) {
    return s.noCameraFoundHint;
  }

  return source == ImageSource.camera
      ? s.couldNotOpenCameraCheckPermissions
      : s.couldNotOpenGalleryCheckPermissions;
}
