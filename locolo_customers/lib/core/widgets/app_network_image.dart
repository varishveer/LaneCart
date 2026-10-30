import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A high-performance network image widget that downsamples image decoding
/// in memory (`cacheWidth`/`cacheHeight`) to prevent memory leaks, UI isolate
/// stutter, and phone screen freezing on lower-end devices.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.cacheWidth = 400,
    this.cacheHeight = 400,
    this.errorWidget,
    this.loadingWidget,
  });

  final String? url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final int? cacheHeight;
  final Widget? errorWidget;
  final Widget? loadingWidget;

  @override
  Widget build(BuildContext context) {
    final src = url?.trim() ?? '';
    if (src.isEmpty) {
      return errorWidget ?? _defaultError();
    }

    return Image.network(
      src,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      cacheHeight: cacheHeight,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded || frame != null) {
          return child;
        }
        return loadingWidget ??
            ColoredBox(
              color: AppColors.lavender.withValues(alpha: 0.35),
            );
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? _defaultError();
      },
    );
  }

  Widget _defaultError() {
    return errorWidget ??
        Container(
          color: AppColors.lavender.withValues(alpha: 0.3),
          child: Center(
            child: Icon(
              Icons.shopping_bag_outlined,
              size: 24,
              color: AppColors.primaryPurple.withValues(alpha: 0.4),
            ),
          ),
        );
  }
}
