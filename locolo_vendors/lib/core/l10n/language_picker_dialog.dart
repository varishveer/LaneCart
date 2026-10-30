import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_button.dart';
import 'app_language.dart';
import 'l10n_scope.dart';
import 'locale_controller.dart';

/// First-launch / profile language preference dialog.
Future<AppLanguage?> showLanguagePreferenceDialog(
  BuildContext context, {
  bool firstLaunch = false,
  AppLanguage? initial,
}) {
  final controller = context.localeController;
  return showDialog<AppLanguage>(
    context: context,
    barrierDismissible: !firstLaunch,
    builder: (dialogContext) {
      return _LanguagePreferenceDialog(
        firstLaunch: firstLaunch,
        initial: initial ?? controller.language,
        controller: controller,
      );
    },
  );
}

class _LanguagePreferenceDialog extends StatefulWidget {
  const _LanguagePreferenceDialog({
    required this.firstLaunch,
    required this.initial,
    required this.controller,
  });

  final bool firstLaunch;
  final AppLanguage initial;
  final LocaleController controller;

  @override
  State<_LanguagePreferenceDialog> createState() =>
      _LanguagePreferenceDialogState();
}

class _LanguagePreferenceDialogState extends State<_LanguagePreferenceDialog> {
  late AppLanguage _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  Future<void> _confirm() async {
    await widget.controller.setLanguage(_selected);
    if (!mounted) return;
    Navigator.of(context).pop(_selected);
  }

  @override
  Widget build(BuildContext context) {
    // Preview copy in the language being hovered/selected.
    final preview = context.s;
    // Use selected language labels for the dialog chrome while choosing.
    final title = switch (_selected) {
      AppLanguage.english => 'Choose your language',
      AppLanguage.hinglish => 'Apni language choose karo',
      AppLanguage.hindi => 'अपनी भाषा चुनें',
    };
    final subtitle = switch (_selected) {
      AppLanguage.english =>
        'You can change this anytime from Profile',
      AppLanguage.hinglish =>
        'Ye baad mein Profile se change kar sakte ho',
      AppLanguage.hindi => 'आप इसे कभी भी प्रोफ़ाइल से बदल सकते हैं',
    };
    final continueText = switch (_selected) {
      AppLanguage.english => 'Continue',
      AppLanguage.hinglish => 'Continue',
      AppLanguage.hindi => 'जारी रखें',
    };

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.infoBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.translate_rounded,
                  color: AppColors.primaryPurple,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.headingSerif(
                    size: 20,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: AppTheme.body(size: 12.5, height: 1.35),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final lang in AppLanguage.values) ...[
            _LanguageOptionTile(
              language: lang,
              selected: _selected == lang,
              onTap: () => setState(() => _selected = lang),
            ),
            if (lang != AppLanguage.values.last) const SizedBox(height: 8),
          ],
          if (!widget.firstLaunch) ...[
            const SizedBox(height: 4),
            Text(
              preview.changeLanguage,
              style: AppTheme.body(size: 11, color: AppColors.textGray),
            ),
          ],
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        if (!widget.firstLaunch)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(preview.cancel, style: AppTheme.body(size: 14)),
          ),
        PremiumButton(
          label: continueText,
          size: PremiumButtonSize.compact,
          showArrow: false,
          onPressed: _confirm,
        ),
      ],
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.language,
    required this.selected,
    required this.onTap,
  });

  final AppLanguage language;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryPurple.withValues(alpha: 0.08)
                : AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryPurple
                  : AppColors.borderGray,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.nativeLabel,
                      style: AppTheme.body(
                        size: 15,
                        color: AppColors.textDark,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      language.subtitle,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: selected
                    ? AppColors.primaryPurple
                    : AppColors.borderGray,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
