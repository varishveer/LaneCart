import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../l10n/l10n_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';

/// Opens phone dialer or WhatsApp for Lane Cart support numbers.
class SupportContact {
  SupportContact._();

  static String display(String digits) {
    final d = digits.replaceAll(RegExp(r'\D'), '');
    if (d.length == 10) {
      return '${d.substring(0, 5)} ${d.substring(5)}';
    }
    return digits;
  }

  static Future<void> call(BuildContext context, String digits) async {
    final s = context.s;
    final phone = digits.replaceAll(RegExp(r'\D'), '');
    final uri = Uri(scheme: 'tel', path: '+91$phone');
    try {
      final ok = await launchUrl(uri);
      if (!ok && context.mounted) {
        showAppWarning(context, s.couldNotOpenPhoneDialer);
      }
    } catch (_) {
      if (context.mounted) {
        showAppWarning(context, s.couldNotOpenPhoneDialer);
      }
    }
  }

  static Future<void> whatsapp(BuildContext context, String digits) async {
    final s = context.s;
    final phone = digits.replaceAll(RegExp(r'\D'), '');
    final text = Uri.encodeComponent(s.supportWhatsAppPrefill);
    final candidates = [
      Uri.parse('https://wa.me/91$phone?text=$text'),
      Uri.parse('whatsapp://send?phone=91$phone&text=$text'),
    ];
    for (final uri in candidates) {
      try {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {}
    }
    if (context.mounted) {
      showAppWarning(
        context,
        s.whatsappNotAvailableCall(display(phone)),
      );
    }
  }

  static Future<void> pickAndCall(BuildContext context) {
    final s = context.s;
    return _pickNumber(
      context,
      title: s.callSupport,
      subtitle: s.chooseNumberToDial,
      onPick: (digits) => call(context, digits),
    );
  }

  static Future<void> pickAndWhatsApp(BuildContext context) {
    final s = context.s;
    return _pickNumber(
      context,
      title: s.whatsappSupport,
      subtitle: s.chooseNumberToChat,
      onPick: (digits) => whatsapp(context, digits),
    );
  }

  static Future<void> _pickNumber(
    BuildContext context, {
    required String title,
    required String subtitle,
    required Future<void> Function(String digits) onPick,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2EBF3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: AppTheme.headingSerif(
                    size: 20,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTheme.body(size: 13)),
                const SizedBox(height: 10),
                for (final phone in AppConfig.supportPhones)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.phone_rounded,
                      color: AppColors.primaryPurple,
                    ),
                    title: Text(
                      display(phone),
                      style: AppTheme.body(
                        size: 15,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primaryPurple.withValues(alpha: 0.5),
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onPick(phone);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
