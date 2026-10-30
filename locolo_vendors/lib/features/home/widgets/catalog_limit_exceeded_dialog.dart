import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../models/catalog_compliance.dart';

Future<void> showCatalogLimitExceededDialog(
  BuildContext context, {
  required CatalogCompliance compliance,
  VoidCallback? onGoToInventory,
}) {
  if (compliance.isCompliant) {
    return Future.value();
  }

  final s = context.s;

  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.yellow.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.textDark,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                s.planLimitExceeded,
                style: AppTheme.body(
                  size: 18,
                  weight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                compliance.message ??
                    s.catalogExceedsPlan(
                      s.localizedPlanLabel(compliance.planLabel),
                    ),
                style: AppTheme.body(
                  size: 14,
                  color: AppColors.textDark.withValues(alpha: 0.78),
                  height: 1.5,
                ),
              ),
              if (compliance.issues.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  s.whatToFix,
                  style: AppTheme.body(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 8),
                ...compliance.issues.map(
                  (issue) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 14)),
                        Expanded(
                          child: Text(
                            issue.summaryFor(s),
                            style: AppTheme.body(
                              size: 13,
                              color: AppColors.textDark.withValues(alpha: 0.72),
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                s.deleteExtraFromInventory,
                style: AppTheme.body(
                  size: 12,
                  color: AppColors.textDark.withValues(alpha: 0.6),
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              s.later,
              style: AppTheme.body(
                size: 14,
                weight: FontWeight.w600,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
          if (onGoToInventory != null)
            PremiumButton(
              label: s.goToInventory,
              size: PremiumButtonSize.compact,
              showArrow: false,
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onGoToInventory();
              },
            ),
        ],
      );
    },
  );
}
