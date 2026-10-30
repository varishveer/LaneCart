import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import 'widgets/profile_sub_screen.dart';

enum HelpSupportScope { help, support, all }

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key, this.scope = HelpSupportScope.all});

  final HelpSupportScope scope;

  Future<void> _call(BuildContext context, String digits) async {
    final phone = digits.replaceAll(RegExp(r'\D'), '');
    final uri = Uri(scheme: 'tel', path: '+91$phone');
    final ok = await launchUrl(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenDialer),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _whatsapp(BuildContext context, String digits) async {
    final phone = digits.replaceAll(RegExp(r'\D'), '');
    final text = Uri.encodeComponent(
      'Hi Lane Cart support, I need help with a delivery.',
    );
    final uri = Uri.parse('https://wa.me/91$phone?text=$text');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenWhatsApp),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _email(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppConfig.supportEmail,
      queryParameters: {'subject': 'Lane Cart Delivery partner support'},
    );
    final ok = await launchUrl(uri);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.s.couldNotOpenEmail),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.primaryPurple,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final showHelp = scope == HelpSupportScope.help || scope == HelpSupportScope.all;
    final showSupport =
        scope == HelpSupportScope.support || scope == HelpSupportScope.all;

    final title = switch (scope) {
      HelpSupportScope.help => s.help,
      HelpSupportScope.support => s.support,
      HelpSupportScope.all => s.helpSupport,
    };

    final note = switch (scope) {
      HelpSupportScope.help =>
        'FAQs and delivery guidelines to help you complete orders smoothly.',
      HelpSupportScope.support =>
        'Need help with an order, payout, or your partner account? Call or WhatsApp either support number — both work.',
      HelpSupportScope.all =>
        'Need help with an order, payout, or your partner account? Call or WhatsApp either support number — both work.',
    };

    return ProfileSubScreenScaffold(
      title: title,
      children: [
        ProfileNoteCard(text: note),
        if (showSupport)
          _ContactCard(
            onCall: (phone) => _call(context, phone),
            onWhatsApp: (phone) => _whatsapp(context, phone),
            onEmail: () => _email(context),
          ),
        if (showHelp) ...[
          _GuidelineSection(
            title: s.deliveryGuidelines,
            icon: Icons.local_shipping_outlined,
            bullets: const [
              'Go ONLINE only when you are ready to accept deliveries.',
              'Accept an order only if you can complete pickup and drop on time.',
              'Verify products at the vendor shop before leaving the pickup point.',
              'Handle packages carefully — no opening or using customer items.',
              'Follow the Google Maps route from vendor address (pickup) to customer address (drop).',
              'Call the customer on arrival; wait a reasonable time before contacting support.',
              'Mark delivery complete only after the customer has received the order.',
            ],
          ),
          _GuidelineSection(
            title: s.partnerConduct,
            icon: Icons.handshake_outlined,
            bullets: const [
              'Be polite with vendors and customers at all times.',
              'Do not demand extra cash beyond the order amount shown in the app.',
              'Do not share customer phone numbers or addresses outside delivery work.',
              'Do not cancel or reject accepted orders without a valid reason.',
              'Keep your profile, vehicle, and bank details updated and accurate.',
            ],
          ),
          _GuidelineSection(
            title: s.safetyRules,
            icon: Icons.health_and_safety_outlined,
            bullets: const [
              'Wear a helmet and follow traffic rules while on delivery.',
              'Do not take unsafe shortcuts or overload your vehicle.',
              'If you feel unsafe at a drop location, leave and contact support immediately.',
              'Do not deliver prohibited or suspicious packages — report to support.',
            ],
          ),
          _GuidelineSection(
            title: s.payoutsAccount,
            icon: Icons.payments_outlined,
            bullets: const [
              'Earnings from completed deliveries are settled to your linked bank/UPI.',
              'Check Bank & payouts in Profile if settlement details look wrong.',
              'Support may ask for Order ID when helping with payout issues.',
              'Going OFFLINE stops new orders but does not cancel active deliveries.',
            ],
          ),
          const _FaqCard(
            items: [
              (
                'How do I start receiving orders?',
                'Open Home, switch to ONLINE, then accept new orders from New orders to deliver.',
              ),
              (
                'What if the customer is unavailable?',
                'Call the customer from order details. If still unavailable, contact Lane Cart support with the Order ID.',
              ),
              (
                'Can I edit my bank details?',
                'Yes. Open Profile → Bank & payouts → Edit, update details, then Save changes.',
              ),
              (
                'When will I get paid?',
                'Completed deliveries are settled as per your payout mode (usually daily). Check Earnings for today/yesterday totals.',
              ),
              (
                'What if Google Maps does not open?',
                'Make sure Google Maps is installed. You can also copy the vendor and customer addresses from Order details.',
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.onCall,
    required this.onWhatsApp,
    required this.onEmail,
  });

  final ValueChanged<String> onCall;
  final ValueChanged<String> onWhatsApp;
  final VoidCallback onEmail;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.contactSupport,
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hours · ${AppConfig.supportHours}',
            style: AppTheme.body(size: 12, color: AppColors.textGray),
          ),
          const SizedBox(height: 12),
          for (final phone in AppConfig.supportPhones) ...[
            _ContactActionTile(
              icon: Icons.phone_rounded,
              title: AppConfig.displayPhone(phone),
              subtitle: s.tapToCall,
              onTap: () => onCall(phone),
            ),
            const SizedBox(height: 8),
            _ContactActionTile(
              icon: Icons.chat_rounded,
              title: 'WhatsApp · ${AppConfig.displayPhone(phone)}',
              subtitle: s.tapToChat,
              onTap: () => onWhatsApp(phone),
            ),
            const SizedBox(height: 8),
          ],
          _ContactActionTile(
            icon: Icons.email_outlined,
            title: AppConfig.supportEmail,
            subtitle: s.tapToEmail,
            onTap: onEmail,
          ),
        ],
      ),
    );
  }
}

class _ContactActionTile extends StatelessWidget {
  const _ContactActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.offWhite,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.lavender,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryPurple),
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
                      style: AppTheme.body(size: 11, color: AppColors.textGray),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryPurple.withValues(alpha: 0.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuidelineSection extends StatelessWidget {
  const _GuidelineSection({
    required this.title,
    required this.icon,
    required this.bullets,
  });

  final String title;
  final IconData icon;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.white, AppColors.lavender],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.neonPurple],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: AppColors.yellow),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: AppTheme.headingSerif(
                    size: 16,
                    color: AppColors.primaryPurple,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < bullets.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '•  ',
                  style: AppTheme.body(
                    size: 14,
                    color: AppColors.primaryPurple,
                    weight: FontWeight.w700,
                  ),
                ),
                Expanded(
                  child: Text(
                    bullets[i],
                    style: AppTheme.body(
                      size: 13,
                      color: AppColors.textGray,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
            if (i < bullets.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _FaqCard extends StatelessWidget {
  const _FaqCard({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primaryPurple.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FAQs',
            style: AppTheme.headingSerif(
              size: 16,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < items.length; i++) ...[
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 8),
                title: Text(
                  items[i].$1,
                  style: AppTheme.body(
                    size: 14,
                    color: AppColors.textDark,
                    weight: FontWeight.w600,
                  ),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      items[i].$2,
                      style: AppTheme.body(
                        size: 13,
                        color: AppColors.textGray,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < items.length - 1)
              Divider(
                height: 1,
                color: AppColors.borderGray.withValues(alpha: 0.8),
              ),
          ],
        ],
      ),
    );
  }
}
