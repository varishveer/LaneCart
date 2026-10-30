import 'package:flutter/material.dart';

import '../../../core/mock/enquiry_mock_data.dart';
import '../../../core/motion/pressable_scale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_surfaces.dart';
import 'enquiry_photo_image.dart';

class EnquiryHistoryCard extends StatelessWidget {
  const EnquiryHistoryCard({
    super.key,
    required this.item,
    this.onTap,
  });

  final EnquiryItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (item.status) {
      EnquiryStatus.found => AppColors.mint,
      EnquiryStatus.searching => AppColors.neonPurple,
      EnquiryStatus.notFound => const Color(0xFFE53935),
    };

    final statusBg = switch (item.status) {
      EnquiryStatus.found => const Color(0xFFE8FAF3),
      EnquiryStatus.searching => AppColors.lavender,
      EnquiryStatus.notFound => const Color(0xFFFFEBEE),
    };

    final hasPhoto =
        item.photoPath != null && item.photoPath!.trim().isNotEmpty;

    return PressableScale(
      onTap: onTap,
      child: Container(
        decoration: AppSurfaces.card(
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 88,
                child: hasPhoto
                    ? buildEnquiryPhoto(
                        path: item.photoPath,
                        fallbackColor: item.accentColor ?? AppColors.lavender,
                      )
                    : _ThumbPlaceholder(
                        color: item.accentColor ?? AppColors.lavender,
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.productName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                size: 14,
                                color: AppColors.textDark,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textGray.withValues(alpha: 0.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          item.statusLabel,
                          style: AppTheme.body(
                            size: 10,
                            color: statusColor,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.trackingMessage,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          size: 11.5,
                          color: AppColors.textGray,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(size: 12, height: 1.3),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${item.id} · ${_formatDate(item.submittedAt)}',
                        style: AppTheme.body(
                          size: 11,
                          color: AppColors.textGray,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          color: AppColors.primaryPurple.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}
