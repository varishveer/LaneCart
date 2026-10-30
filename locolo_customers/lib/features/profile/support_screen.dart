import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/brand/app_brand.dart';
import '../../core/config/app_config.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/support/legal_links.dart';
import '../../core/support/support_contact.dart';
import '../../core/support/support_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_feedback.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import 'models/help_support_content.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _messageController = TextEditingController();
  final _supportService = SupportService();
  bool _sending = false;
  bool _loadingTickets = true;
  List<SupportTicket> _tickets = const [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() => _loadingTickets = true);
    try {
      final tickets = await _supportService.fetchMyTickets();
      if (!mounted) return;
      setState(() {
        _tickets = tickets;
        _loadingTickets = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingTickets = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (_sending) return;
    if (text.length < 8) {
      showAppWarning(context, context.s.describeIssueHint);
      return;
    }

    setState(() => _sending = true);
    try {
      final ticket = await _supportService.sendMessage(message: text);
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messageController.clear();
      });
      final ticketNo = ticket['ticketNumber']?.toString() ?? '';
      showAppWarning(
        context,
        ticketNo.isEmpty
            ? context.s.sendMessage
            : '${context.s.sendMessage} · $ticketNo',
        error: false,
      );
      await _loadTickets();
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      showAppWarning(context, context.s.somethingWrong);
    }
  }

  void _copyEmail() {
    Clipboard.setData(const ClipboardData(text: AppConfig.supportEmail));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: AppColors.primaryPurple,
        content: Text(
          context.s.copy,
          style: AppTheme.body(size: 13, color: AppColors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final faqs = [
      (q: s.faqDeliveryQ, a: s.faqDeliveryA),
      (q: s.faqCancelQ, a: s.faqCancelA),
      (q: s.faqReturnQ, a: s.faqReturnA),
      (q: s.faqEnquiryQ, a: s.faqEnquiryA),
    ];
    final policySections = CustomerHelpSupportContent.policySections;

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                child: Row(
                  children: [
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: const SizedBox(
                          width: 42,
                          height: 42,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.primaryPurple,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.helpSupport,
                        style: AppTheme.headingSerif(
                          size: 24,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    4,
                    16,
                    24 + MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Text(
                      s.supportIntro,
                      style: AppTheme.body(size: 13.5, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'My tickets',
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_loadingTickets)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_tickets.isEmpty)
                      Text(
                        'No support tickets yet. Send a message below.',
                        style: AppTheme.body(
                          size: 13,
                          color: AppColors.textGray,
                        ),
                      )
                    else
                      for (final ticket in _tickets) ...[
                        _TicketCard(ticket: ticket),
                        const SizedBox(height: 8),
                      ],
                    const SizedBox(height: 14),
                    for (final phone in AppConfig.supportPhones) ...[
                      _SupportNumberCard(phone: phone),
                      const SizedBox(height: 10),
                    ],
                    Material(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        onTap: _copyEmail,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE2EBF3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.mail_outline_rounded,
                                color: AppColors.primaryPurple,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  AppConfig.supportEmail,
                                  style: AppTheme.body(
                                    size: 13.5,
                                    color: AppColors.textDark,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                s.copy,
                                style: AppTheme.body(
                                  size: 12,
                                  color: AppColors.primaryPurple,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.faqs,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final faq in faqs) ...[
                      _FaqTile(question: faq.q, answer: faq.a),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      s.policiesAndGuidelines,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _LegalLinkTile(
                      title: s.termsOfService,
                      subtitle: s.openInBrowser,
                      icon: Icons.description_outlined,
                      onTap: () => LegalLinks.openTerms(),
                    ),
                    const SizedBox(height: 8),
                    _LegalLinkTile(
                      title: s.privacyPolicy,
                      subtitle: s.openInBrowser,
                      icon: Icons.privacy_tip_outlined,
                      onTap: () => LegalLinks.openPrivacy(),
                    ),
                    const SizedBox(height: 10),
                    for (final section in policySections) ...[
                      _PolicySectionTile(section: section),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      s.sendAMessage,
                      style: AppTheme.headingSerif(
                        size: 18,
                        color: AppColors.primaryPurple,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _messageController,
                      onChanged: (_) => setState(() {}),
                      maxLines: 3,
                      scrollPadding: const EdgeInsets.only(bottom: 140),
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textDark,
                      ),
                      decoration: InputDecoration(
                        hintText: s.describeIssueHint,
                        hintStyle: AppTheme.body(
                          size: 13,
                          color: AppColors.textGray,
                        ),
                        filled: true,
                        fillColor: AppColors.white,
                        contentPadding: const EdgeInsets.all(14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: Color(0xFFE2EBF3)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide:
                              const BorderSide(color: Color(0xFFE2EBF3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: AppColors.primaryPurple,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: s.sendMessage,
                      expanded: true,
                      showArrow: false,
                      icon: Icons.send_rounded,
                      isLoading: _sending,
                      onPressed: _sending ? null : _sendMessage,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${AppBrand.name} · ${AppBrand.market}',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(size: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2EBF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket.ticketNumber.isEmpty
                      ? 'Ticket'
                      : ticket.ticketNumber,
                  style: AppTheme.body(
                    size: 14,
                    color: AppColors.textDark,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                ticket.isResolved ? 'Resolved' : 'Open',
                style: AppTheme.body(
                  size: 12,
                  color: ticket.isResolved
                      ? const Color(0xFF1B7A3D)
                      : AppColors.primaryPurple,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ticket.message,
            style: AppTheme.body(size: 13, color: AppColors.textDark, height: 1.35),
          ),
          if (ticket.adminNote.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Lane Cart reply',
              style: AppTheme.body(
                size: 11,
                color: AppColors.textGray,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              ticket.adminNote,
              style: AppTheme.body(
                size: 13,
                color: AppColors.primaryPurple,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SupportNumberCard extends StatelessWidget {
  const _SupportNumberCard({required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(18),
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
            child: const Icon(
              Icons.support_agent_rounded,
              color: AppColors.primaryPurple,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              SupportContact.display(phone),
              style: AppTheme.body(
                size: 15,
                color: AppColors.textDark,
                weight: FontWeight.w800,
              ),
            ),
          ),
          _MiniAction(
            icon: Icons.call_rounded,
            label: s.call,
            onTap: () => SupportContact.call(context, phone),
          ),
          const SizedBox(width: 6),
          _MiniAction(
            icon: Icons.chat_rounded,
            label: s.whatsappShort,
            onTap: () => SupportContact.whatsapp(context, phone),
          ),
        ],
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.lavender.withValues(alpha: 0.65),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryPurple),
              const SizedBox(height: 2),
              Text(
                label,
                style: AppTheme.body(
                  size: 10,
                  color: AppColors.primaryPurple,
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  const _FaqTile({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          iconColor: AppColors.primaryPurple,
          collapsedIconColor: AppColors.primaryPurple,
          title: Text(
            question,
            style: AppTheme.body(
              size: 13.5,
              color: AppColors.textDark,
              weight: FontWeight.w700,
            ),
          ),
          children: [
            Text(
              answer,
              style: AppTheme.body(size: 12.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalLinkTile extends StatelessWidget {
  const _LegalLinkTile({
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
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2EBF3)),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primaryPurple, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.body(
                        size: 13.5,
                        color: AppColors.textDark,
                        weight: FontWeight.w800,
                      ),
                    ),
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
              const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicySectionTile extends StatelessWidget {
  const _PolicySectionTile({required this.section});

  final HelpSection section;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppSurfaces.card(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          iconColor: AppColors.primaryPurple,
          collapsedIconColor: AppColors.primaryPurple,
          leading: Icon(section.icon, color: AppColors.primaryPurple, size: 20),
          title: Text(
            section.title,
            style: AppTheme.body(
              size: 13.5,
              color: AppColors.textDark,
              weight: FontWeight.w800,
            ),
          ),
          children: [
            for (var i = 0; i < section.blocks.length; i++) ...[
              _PolicyBlock(block: section.blocks[i]),
              if (i != section.blocks.length - 1) const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _PolicyBlock extends StatelessWidget {
  const _PolicyBlock({required this.block});

  final HelpBlock block;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (block.heading != null && block.heading!.isNotEmpty)
          Text(
            block.heading!,
            style: AppTheme.body(
              size: 12.8,
              color: AppColors.textDark,
              weight: FontWeight.w800,
            ),
          ),
        if (block.heading != null &&
            block.heading!.isNotEmpty &&
            ((block.paragraph?.isNotEmpty ?? false) || block.bullets.isNotEmpty))
          const SizedBox(height: 6),
        if (block.paragraph != null && block.paragraph!.isNotEmpty)
          Text(
            block.paragraph!,
            style: AppTheme.body(
              size: 12.5,
              color: AppColors.textGray,
              height: 1.45,
            ),
          ),
        if ((block.paragraph?.isNotEmpty ?? false) && block.bullets.isNotEmpty)
          const SizedBox(height: 6),
        for (final bullet in block.bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryPurple,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    bullet,
                    style: AppTheme.body(
                      size: 12.5,
                      color: AppColors.textGray,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
