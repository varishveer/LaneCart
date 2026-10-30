import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';

const _defaultPhotoAsset = 'assets/images/lane_cart_logo.png';

/// Returns `null` if dismissed, empty string if reset to default, otherwise file path.
Future<String?> showProfilePhotoSheet(
  BuildContext context, {
  String? currentPhotoPath,
}) {
  return showPremiumSheet<String?>(
    context: context,
    builder: (context) =>
        _ProfilePhotoSheet(currentPhotoPath: currentPhotoPath),
  );
}

class _ProfilePhotoSheet extends StatefulWidget {
  const _ProfilePhotoSheet({this.currentPhotoPath});

  final String? currentPhotoPath;

  @override
  State<_ProfilePhotoSheet> createState() => _ProfilePhotoSheetState();
}

class _ProfilePhotoSheetState extends State<_ProfilePhotoSheet> {
  final ImagePicker _picker = ImagePicker();
  String? _selectedPhotoPath;
  bool _isPicking = false;

  @override
  void initState() {
    super.initState();
    _selectedPhotoPath = widget.currentPhotoPath;
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isPicking) return;

    setState(() => _isPicking = true);
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (file != null && mounted) {
        setState(() => _selectedPhotoPath = file.path);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.s.couldNotPickImage,
            style: AppTheme.body(size: 13, color: AppColors.white),
          ),
          backgroundColor: AppColors.primaryPurple,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removePhoto() {
    setState(() => _selectedPhotoPath = null);
  }

  void _savePhoto() {
    Navigator.of(context).pop(_selectedPhotoPath ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final media = MediaQuery.of(context);
    final sheetHeight = media.size.height * (2 / 3);
    final bottomInset = media.viewPadding.bottom;
    final hasCustomPhoto =
        _selectedPhotoPath != null && _selectedPhotoPath!.isNotEmpty;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.white, AppColors.lavender],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x332E005C),
              blurRadius: 28,
              offset: Offset(0, -8),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderGray,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.changeProfilePhoto,
                          style: AppTheme.headingSerif(
                            size: 22,
                            color: AppColors.primaryPurple,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.chooseNewProfilePhoto,
                          style: AppTheme.body(size: 12, color: AppColors.textGray),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    color: AppColors.textGray,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 128,
              height: 128,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryPurple,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryPurple.withValues(alpha: 0.22),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _ProfilePhotoPreview(path: _selectedPhotoPath),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasCustomPhoto ? s.newPhotoSelected : s.currentProfilePhoto,
              style: AppTheme.body(size: 11.5, color: AppColors.textGray),
            ),
            const SizedBox(height: 18),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
                children: [
                  _PhotoOptionTile(
                    icon: Icons.photo_library_outlined,
                    iconColor: AppColors.primaryPurple,
                    iconBg: AppColors.infoBg,
                    title: s.chooseFromGallery,
                    subtitle: s.pickExistingPhotoSubtitle,
                    onTap: _isPicking ? null : () => _pickImage(ImageSource.gallery),
                  ),
                  const SizedBox(height: 10),
                  _PhotoOptionTile(
                    icon: Icons.photo_camera_outlined,
                    iconColor: AppColors.electricBlue,
                    iconBg: const Color(0xFFE8F4FD),
                    title: s.takeAPhoto,
                    subtitle: s.takePhotoCameraSubtitle,
                    onTap: _isPicking ? null : () => _pickImage(ImageSource.camera),
                  ),
                  if (hasCustomPhoto) ...[
                    const SizedBox(height: 10),
                    _PhotoOptionTile(
                      icon: Icons.delete_outline_rounded,
                      iconColor: const Color(0xFFE53935),
                      iconBg: const Color(0xFFFFEBEE),
                      title: s.removePhotoTitle,
                      subtitle: s.defaultLogoSubtitle,
                      onTap: _removePhoto,
                    ),
                  ],
                  const SizedBox(height: 18),
                  PremiumButton(
                    label: s.saveProfilePhoto,
                    expanded: true,
                    borderRadius: 16,
                    isLoading: _isPicking,
                    showArrow: false,
                    onPressed: _isPicking ? null : _savePhoto,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePhotoPreview extends StatelessWidget {
  const _ProfilePhotoPreview({this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    return buildProfilePhotoImage(
      photoPath: path,
      fit: path == null || path!.isEmpty ? BoxFit.contain : BoxFit.cover,
    );
  }
}

class _PhotoOptionTile extends StatelessWidget {
  const _PhotoOptionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primaryPurple.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: AppTheme.body(size: 11.5, color: AppColors.textGray),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.textGray.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget buildProfilePhotoImage({
  required String? photoPath,
  required BoxFit fit,
}) {
  if (photoPath != null && photoPath.isNotEmpty) {
    if (photoPath.startsWith('http')) {
      return Image.network(photoPath, fit: fit);
    }
    return Image.file(File(photoPath), fit: fit);
  }
  return Image.asset(_defaultPhotoAsset, fit: fit);
}
