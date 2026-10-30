import 'package:flutter/material.dart';

import '../../core/l10n/app_language.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_button.dart';
import 'widgets/profile_sub_screen.dart';

class AppLanguageScreen extends StatefulWidget {
  const AppLanguageScreen({super.key});

  @override
  State<AppLanguageScreen> createState() => _AppLanguageScreenState();
}

class _AppLanguageScreenState extends State<AppLanguageScreen> {
  late AppLanguage _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = LocaleController.instance.language;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await context.localeController.setLanguage(_selected);
    if (!mounted) return;
    setState(() => _saving = false);
    final s = context.s;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.languageSaved),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primaryPurple,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return ProfileSubScreenScaffold(
      title: s.appLanguage,
      bottom: PremiumButton(
        label: _saving ? s.saving : s.saveLanguage,
        expanded: true,
        showArrow: false,
        onPressed: _saving ? null : _save,
      ),
      children: [
        ProfileNoteCard(text: s.languageNote),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < AppLanguage.values.length; i++) ...[
                _LanguageTile(
                  language: AppLanguage.values[i],
                  selected: _selected == AppLanguage.values[i],
                  onTap: () =>
                      setState(() => _selected = AppLanguage.values[i]),
                ),
                if (i < AppLanguage.values.length - 1)
                  const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile({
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
                : AppColors.offWhite,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  selected ? AppColors.primaryPurple : AppColors.borderGray,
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
                color:
                    selected ? AppColors.primaryPurple : AppColors.borderGray,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
