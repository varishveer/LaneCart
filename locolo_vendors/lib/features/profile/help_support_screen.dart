import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/support/legal_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/staggered_entrance.dart';
import 'models/help_support_content.dart';
import 'widgets/help_support_widgets.dart';
import 'widgets/profile_shared_widgets.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key, this.scope = HelpSupportScope.all});

  final HelpSupportScope scope;

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  int? _expandedSectionIndex;

  HelpSupportScope get _scope => widget.scope;
  bool get _isSupportLayout => _scope == HelpSupportScope.support;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _copyEmail() {
    Clipboard.setData(ClipboardData(text: HelpSupportContent.supportEmail));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          context.s.emailCopied,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  String _scopeTitle(AppStrings s) => switch (_scope) {
        HelpSupportScope.help => s.help,
        HelpSupportScope.support => s.supportLabel,
        HelpSupportScope.all => s.helpSupport,
      };

  String _sectionsHeading(AppStrings s) => switch (_scope) {
        HelpSupportScope.help => s.faqHeading,
        HelpSupportScope.support => s.policiesHeading,
        HelpSupportScope.all => s.policiesHeading,
      };

  void _toggleSection(int sectionIndex) {
    setState(() {
      _expandedSectionIndex =
          _expandedSectionIndex == sectionIndex ? null : sectionIndex;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final sections = _scope.sectionsFor(s);
    var entranceIndex = 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F9),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StaggeredEntrance(
              controller: _entranceController,
              index: 0,
              child: ProfileSubScreenHeader(title: _scopeTitle(s)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                children: [
                  if (_scope.showWelcome) ...[
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: entranceIndex++,
                      child: const HelpWelcomeCard(),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_isSupportLayout) ...[
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: entranceIndex++,
                      child: const SupportHeroBanner(),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (_scope.showContact) ...[
                    StaggeredEntrance(
                      controller: _entranceController,
                      index: entranceIndex++,
                      child: HelpContactCard(onCopyEmail: _copyEmail),
                    ),
                    const SizedBox(height: 18),
                  ],
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: entranceIndex++,
                    child: HelpPoliciesSectionHeader(
                      title: _sectionsHeading(s),
                      subtitle: _isSupportLayout ? s.tapPolicySubtitle : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StaggeredEntrance(
                    controller: _entranceController,
                    index: entranceIndex++,
                    child: Column(
                      children: [
                        _BrowserLegalTile(
                          title: s.termsOfService,
                          subtitle: s.openInBrowser,
                          icon: Icons.description_outlined,
                          onTap: () => LegalLinks.openTerms(),
                        ),
                        const SizedBox(height: 8),
                        _BrowserLegalTile(
                          title: s.privacyPolicy,
                          subtitle: s.openInBrowser,
                          icon: Icons.privacy_tip_outlined,
                          onTap: () => LegalLinks.openPrivacy(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...sections.asMap().entries.map((entry) {
                    final sectionIndex = entry.key;
                    final section = entry.value;
                    final index = entranceIndex++;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StaggeredEntrance(
                        controller: _entranceController,
                        index: index,
                        child: HelpAccordionTile(
                          section: section,
                          isExpanded: _expandedSectionIndex == sectionIndex,
                          onTap: () => _toggleSection(sectionIndex),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrowserLegalTile extends StatelessWidget {
  const _BrowserLegalTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.lavender,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.primaryPurple, size: 20),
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
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTheme.body(
                        size: 11.5,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.primaryPurple.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
