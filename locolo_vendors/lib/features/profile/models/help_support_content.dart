import 'package:flutter/material.dart';

import '../../../core/l10n/app_strings.dart';

enum HelpSupportScope { help, support, all }

extension HelpSupportScopeX on HelpSupportScope {
  String get title => switch (this) {
        HelpSupportScope.help => 'Help',
        HelpSupportScope.support => 'Support',
        HelpSupportScope.all => 'Help & Support',
      };

  String get sectionsHeading => switch (this) {
        HelpSupportScope.help => 'Frequently Asked Questions',
        HelpSupportScope.support => 'Policies & Guidelines',
        HelpSupportScope.all => 'Policies & Guidelines',
      };

  bool get showWelcome => this != HelpSupportScope.support;

  bool get showContact => this != HelpSupportScope.help;

  /// Localized sections for this scope. Use this instead of the (removed)
  /// `sections` getter — sections now need [AppStrings] to build their copy.
  List<HelpSection> sectionsFor(AppStrings s) => switch (this) {
        HelpSupportScope.help => HelpSupportContent.helpSections(s),
        HelpSupportScope.support => HelpSupportContent.supportSections(s),
        HelpSupportScope.all => HelpSupportContent.allSections(s),
      };
}

class HelpBlock {
  const HelpBlock({
    this.heading,
    this.paragraph,
    this.bullets = const [],
  });

  final String? heading;
  final String? paragraph;
  final List<String> bullets;
}

class HelpSection {
  const HelpSection({
    required this.title,
    required this.icon,
    required this.blocks,
  });

  final String title;
  final IconData icon;
  final List<HelpBlock> blocks;
}

/// Builds [HelpSection]s (and the welcome copy) from [AppStrings] so all
/// Help & Support text is localized (English / Hinglish / Hindi).
abstract final class HelpSupportContent {
  static const supportEmail = 'support@lanecart.in';

  static String welcomeText(AppStrings s) => s.helpWelcomeText;

  static HelpSection termsSection(AppStrings s) => HelpSection(
        title: s.helpTermsTitle,
        icon: Icons.description_outlined,
        blocks: const [
          HelpBlock(
            heading: '1. Acceptance of Terms',
            paragraph:
                'Welcome to Lane Cart Vendor. By creating an account, accessing, or using the Lane Cart Vendor App, you agree to comply with and be legally bound by these Terms of Service. If you do not agree with these terms, please do not use the application.',
          ),
          HelpBlock(
            heading: '2. Eligibility',
            paragraph: 'To use the Lane Cart Vendor App, you must:',
            bullets: [
              'Be at least 18 years of age.',
              'Provide accurate business and personal information.',
              'Operate a legitimate business.',
              'Have the authority to register and manage the listed business.',
            ],
          ),
          HelpBlock(
            heading: '3. Vendor Registration',
            paragraph: 'To become a vendor:',
            bullets: [
              'Complete the registration process.',
              'Provide accurate shop details and required documents.',
              'Upload genuine shop information.',
              'Wait for administrative approval before accessing vendor services.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Lane Cart reserves the right to approve or reject any vendor application without prior notice.',
          ),
          HelpBlock(
            heading: '4. Vendor Responsibilities',
            paragraph: 'As a vendor, you agree to:',
            bullets: [
              'Keep shop information accurate and updated.',
              'List genuine products with correct pricing and descriptions.',
              'Maintain available inventory.',
              'Accept and process customer orders promptly.',
              'Package products safely and professionally.',
              'Comply with all applicable local, state, and national laws.',
            ],
          ),
          HelpBlock(
            heading: '5. Orders',
            paragraph: 'Vendors are responsible for:',
            bullets: [
              'Reviewing incoming orders.',
              'Confirming and preparing orders in a timely manner.',
              'Keeping order status updated.',
              'Cooperating with assigned delivery partners.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Repeated cancellation or failure to fulfill confirmed orders may result in account restrictions.',
          ),
          HelpBlock(
            heading: '6. Pricing',
            paragraph: 'Vendors are solely responsible for:',
            bullets: [
              'Product pricing.',
              'Discounts and offers.',
              'Product availability.',
              'Product descriptions.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Lane Cart is not responsible for pricing errors made by vendors.',
          ),
          HelpBlock(
            heading: '7. Subscription Plans',
            paragraph:
                'Some features may require an active subscription. Subscription payments:',
            bullets: [
              'Are made through UPI.',
              'May require manual verification by Lane Cart.',
              'Become active only after successful verification.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Lane Cart reserves the right to modify subscription plans and pricing.',
          ),
          HelpBlock(
            heading: '8. Prohibited Activities',
            paragraph: 'Vendors must not:',
            bullets: [
              'Sell illegal or prohibited products.',
              'Upload misleading product information.',
              'Manipulate prices fraudulently.',
              'Abuse customers or delivery partners.',
              'Attempt unauthorized access to the platform.',
              'Create multiple fraudulent accounts.',
              'Violate applicable laws.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Violation may result in immediate suspension or permanent account termination.',
          ),
          HelpBlock(
            heading: '9. Account Suspension',
            paragraph: 'Lane Cart may suspend or terminate vendor accounts for:',
            bullets: [
              'Fraudulent activity.',
              'Repeated order cancellations.',
              'False business information.',
              'Abuse of customers or staff.',
              'Violation of these Terms.',
            ],
          ),
          HelpBlock(
            heading: '10. Intellectual Property',
            paragraph:
                'All trademarks, logos, designs, software, and platform content remain the property of Lane Cart. Vendors may not copy, distribute, modify, or reuse platform content without written permission.',
          ),
          HelpBlock(
            heading: '11. Limitation of Liability',
            paragraph:
                'Lane Cart acts as a marketplace platform connecting customers, vendors, and delivery partners. Lane Cart shall not be liable for:',
            bullets: [
              'Business losses.',
              'Loss of profits.',
              'Inventory losses.',
              'Customer disputes.',
              'Delivery delays beyond reasonable control.',
              'Technical interruptions.',
            ],
          ),
          HelpBlock(
            heading: '12. Changes to Terms',
            paragraph:
                'Lane Cart may update these Terms of Service at any time. Continued use of the application after updates constitutes acceptance of the revised Terms.',
          ),
          HelpBlock(
            heading: '13. Contact',
            paragraph:
                'For questions regarding these Terms, contact Lane Cart Support through the Help & Support section of the Vendor App.',
          ),
        ],
      );

  static HelpSection privacySection(AppStrings s) => HelpSection(
        title: s.helpPrivacyTitle,
        icon: Icons.privacy_tip_outlined,
        blocks: const [
          HelpBlock(
            heading: '1. Introduction',
            paragraph:
                'Lane Cart values your privacy. This Privacy Policy explains how we collect, use, store, and protect vendor information while using the Lane Cart Vendor App.',
          ),
          HelpBlock(
            heading: '2. Information We Collect',
            paragraph: 'We may collect the following categories of information.',
          ),
          HelpBlock(
            heading: 'Business Information',
            bullets: [
              'Shop name',
              'Shop address',
              'Business category',
              'Shop images',
              'Business description',
            ],
          ),
          HelpBlock(
            heading: 'Personal Information',
            bullets: [
              'Name',
              'Mobile number',
              'Email address (if provided)',
              'Password (encrypted)',
            ],
          ),
          HelpBlock(
            heading: 'Account Information',
            bullets: [
              'Login details',
              'Device information',
              'App version',
              'Authentication tokens',
            ],
          ),
          HelpBlock(
            heading: 'Transaction Information',
            bullets: [
              'Subscription payment details',
              'UPI transaction reference (UTR)',
              'Subscription status',
            ],
          ),
          HelpBlock(
            heading: 'Operational Information',
            bullets: [
              'Product listings',
              'Inventory information',
              'Orders received',
              'Order history',
              'Customer enquiries',
              'Support requests',
            ],
          ),
          HelpBlock(
            heading: '3. How We Use Your Information',
            paragraph: 'Your information is used to:',
            bullets: [
              'Create and manage your vendor account.',
              'Verify business information.',
              'Process subscription requests.',
              'Display products to customers.',
              'Manage customer orders.',
              'Improve application performance.',
              'Provide customer support.',
              'Detect fraud and security issues.',
              'Comply with legal obligations.',
            ],
          ),
          HelpBlock(
            heading: '4. Data Security',
            paragraph:
                'Lane Cart implements reasonable technical and organizational measures to protect your information, including secure authentication and encrypted password storage. However, no online platform can guarantee absolute security.',
          ),
          HelpBlock(
            heading: '5. Sharing of Information',
            paragraph: 'We may share information with:',
            bullets: [
              'Customers (limited business information necessary for orders)',
              'Delivery partners (only information required for deliveries)',
              'Government authorities when legally required',
              'Service providers supporting platform operations',
            ],
          ),
          HelpBlock(
            paragraph:
                'We do not sell vendor personal information to third parties.',
          ),
          HelpBlock(
            heading: '6. Customer Information',
            paragraph:
                'Vendor access to customer information is limited to what is necessary to fulfill orders. Vendors must not:',
            bullets: [
              'Misuse customer information.',
              'Contact customers outside the platform without authorization.',
              'Share customer information with third parties.',
            ],
          ),
          HelpBlock(
            heading: '7. Cookies and Analytics',
            paragraph:
                'The application may collect anonymous analytics and diagnostic information to improve service quality and application performance.',
          ),
          HelpBlock(
            heading: '8. Data Retention',
            paragraph: 'Vendor information may be retained:',
            bullets: [
              'While the account remains active.',
              'As required by applicable law.',
              'For fraud prevention, auditing, dispute resolution, and operational purposes.',
            ],
          ),
          HelpBlock(
            heading: '9. Your Rights',
            paragraph:
                'Subject to applicable law, vendors may:',
            bullets: [
              'Access their account information.',
              'Update business details.',
              'Request correction of inaccurate information.',
              'Request account deactivation.',
              'Contact support regarding personal data.',
            ],
          ),
          HelpBlock(
            paragraph:
                'Certain records may be retained where required for legal or operational reasons.',
          ),
          HelpBlock(
            heading: '10. Account Deletion',
            paragraph:
                'Vendors may request account deletion through Lane Cart Support. Certain business, payment, and transaction records may be retained as required by law or for dispute resolution.',
          ),
          HelpBlock(
            heading: "11. Children's Privacy",
            paragraph:
                'The Lane Cart Vendor App is intended only for individuals who are 18 years of age or older.',
          ),
          HelpBlock(
            heading: '12. Policy Updates',
            paragraph:
                'Lane Cart may revise this Privacy Policy from time to time. The latest version will always be available within the application.',
          ),
          HelpBlock(
            heading: '13. Contact Us',
            paragraph:
                'If you have any questions regarding this Privacy Policy or your personal information, please contact Lane Cart Support through the Help & Support section of the Vendor App.',
          ),
        ],
      );

  static HelpSection vendorPolicySection(AppStrings s) => HelpSection(
        title: s.helpVendorPolicyTitle,
        icon: Icons.storefront_outlined,
        blocks: [
          HelpBlock(paragraph: s.helpVendorPolicyIntro),
          HelpBlock(
            bullets: [
              s.helpVendorPolicy1,
              s.helpVendorPolicy2,
              s.helpVendorPolicy3,
              s.helpVendorPolicy4,
              s.helpVendorPolicy5,
              s.helpVendorPolicy6,
              s.helpVendorPolicy7,
            ],
          ),
          HelpBlock(paragraph: s.helpVendorPolicyOutro),
        ],
      );

  static HelpSection cancellationSection(AppStrings s) => HelpSection(
        title: s.helpCancellationTitle,
        icon: Icons.replay_circle_filled_outlined,
        blocks: [
          HelpBlock(
            heading: s.helpCancellationOrderHeading,
            bullets: [
              s.helpCancellationOrder1,
              s.helpCancellationOrder2,
            ],
          ),
          HelpBlock(
            heading: s.helpCancellationRefundsHeading,
            bullets: [
              s.helpCancellationRefunds1,
              s.helpCancellationRefunds2,
            ],
          ),
        ],
      );

  static HelpSection prohibitedSection(AppStrings s) => HelpSection(
        title: s.helpProhibitedTitle,
        icon: Icons.block_outlined,
        blocks: [
          HelpBlock(
            paragraph: s.helpProhibitedIntro,
            bullets: [
              s.helpProhibited1,
              s.helpProhibited2,
              s.helpProhibited3,
              s.helpProhibited4,
              s.helpProhibited5,
              s.helpProhibited6,
              s.helpProhibited7,
              s.helpProhibited8,
            ],
          ),
          HelpBlock(paragraph: s.helpProhibitedOutro),
        ],
      );

  static HelpSection communitySection(AppStrings s) => HelpSection(
        title: s.helpCommunityTitle,
        icon: Icons.groups_outlined,
        blocks: [
          HelpBlock(
            paragraph: s.helpCommunityIntro,
            bullets: [
              s.helpCommunity1,
              s.helpCommunity2,
              s.helpCommunity3,
              s.helpCommunity4,
              s.helpCommunity5,
            ],
          ),
        ],
      );

  static HelpSection faqSection(AppStrings s) => HelpSection(
        title: s.faqHeading,
        icon: Icons.quiz_outlined,
        blocks: [
          HelpBlock(heading: s.helpFaqRegisterQ, paragraph: s.helpFaqRegisterA),
          HelpBlock(
            heading: s.helpFaqAddProductsQ,
            paragraph: s.helpFaqAddProductsA,
          ),
          HelpBlock(
            heading: s.helpFaqNewOrdersQ,
            paragraph: s.helpFaqNewOrdersA,
          ),
          HelpBlock(
            heading: s.helpFaqEditProductsQ,
            paragraph: s.helpFaqEditProductsA,
          ),
          HelpBlock(
            heading: s.helpFaqDeleteProductsQ,
            paragraph: s.helpFaqDeleteProductsA,
          ),
          HelpBlock(
            heading: s.helpFaqSuspendedQ,
            paragraph: s.helpFaqSuspendedA,
          ),
        ],
      );

  static HelpSection disclaimerSection(AppStrings s) => HelpSection(
        title: s.helpDisclaimerTitle,
        icon: Icons.info_outline_rounded,
        blocks: [
          HelpBlock(paragraph: s.helpDisclaimerBody),
        ],
      );

  static List<HelpSection> helpSections(AppStrings s) => [faqSection(s)];

  static List<HelpSection> supportSections(AppStrings s) => [
        termsSection(s),
        privacySection(s),
        vendorPolicySection(s),
        cancellationSection(s),
        prohibitedSection(s),
        communitySection(s),
        disclaimerSection(s),
      ];

  static List<HelpSection> allSections(AppStrings s) => [
        termsSection(s),
        privacySection(s),
        vendorPolicySection(s),
        cancellationSection(s),
        prohibitedSection(s),
        communitySection(s),
        faqSection(s),
        disclaimerSection(s),
      ];
}
