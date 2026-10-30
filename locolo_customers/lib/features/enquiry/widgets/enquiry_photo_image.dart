import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_network_image.dart';

bool isNetworkEnquiryPhoto(String? path) {
  if (path == null || path.trim().isEmpty) return false;
  final value = path.trim().toLowerCase();
  return value.startsWith('http://') || value.startsWith('https://');
}

Widget buildEnquiryPhoto({
  required String? path,
  BoxFit fit = BoxFit.cover,
  Color? fallbackColor,
}) {
  final color = fallbackColor ?? AppColors.lavender;
  if (path == null || path.trim().isEmpty) {
    return ColoredBox(
      color: color,
      child: Icon(
        Icons.image_outlined,
        color: AppColors.primaryPurple.withValues(alpha: 0.45),
      ),
    );
  }

  if (isNetworkEnquiryPhoto(path)) {
    return AppNetworkImage(
      url: path,
      cacheWidth: 400,
      cacheHeight: 400,
      fit: fit,
      errorWidget: ColoredBox(
        color: color,
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.primaryPurple.withValues(alpha: 0.45),
        ),
      ),
    );
  }

  return Image.file(
    File(path),
    fit: fit,
    cacheWidth: 400,
    cacheHeight: 400,
    errorBuilder: (_, _, _) => ColoredBox(
      color: color,
      child: Icon(
        Icons.broken_image_outlined,
        color: AppColors.primaryPurple.withValues(alpha: 0.45),
      ),
    ),
  );
}
