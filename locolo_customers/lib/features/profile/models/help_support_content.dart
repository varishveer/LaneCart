import 'package:flutter/material.dart';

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

abstract final class CustomerHelpSupportContent {
  static List<HelpSection> get policySections => const [
        HelpSection(
          title: 'Terms of Service',
          icon: Icons.description_outlined,
          blocks: [
            HelpBlock(
              heading: '1. Acceptance of Terms',
              paragraph:
                  'Welcome to Lane Cart. By downloading, accessing, or using the Lane Cart Customer App, you agree to comply with these Terms of Service. If you do not agree with these terms, please discontinue use of the application.',
            ),
            HelpBlock(
              heading: '2. Eligibility',
              paragraph: 'To use Lane Cart, you must:',
              bullets: [
                'Be at least 18 years of age or use the app under the supervision of a parent or legal guardian.',
                'Provide accurate information during account registration.',
                'Use the application only for lawful purposes.',
              ],
            ),
            HelpBlock(
              heading: '3. Account Registration',
              paragraph: 'Customers may:',
              bullets: [
                'Browse products as a guest.',
                'Create an account using the available registration methods.',
                'Log in to access personalized features such as order history, wishlist, saved addresses, and order tracking.',
                'You are responsible for maintaining the confidentiality of your account credentials.',
              ],
            ),
            HelpBlock(
              heading: '4. Shopping & Orders',
              paragraph: 'Customers may:',
              bullets: [
                'Browse products from local businesses.',
                'Add products to their cart.',
                'Place orders using the available payment options.',
                'Track the status of placed orders.',
                'Once an order has been placed, it may not always be possible to modify or cancel it depending on its processing stage.',
              ],
            ),
            HelpBlock(
              heading: '5. Product Information',
              paragraph:
                  'Product information, pricing, availability, and images are provided by individual vendors. While Lane Cart encourages accurate listings, we do not guarantee that all product descriptions, prices, or images will always be complete, accurate, or error-free.',
            ),
            HelpBlock(
              heading: '6. Payments',
              paragraph: 'Lane Cart currently supports:',
              bullets: [
                'Cash on Delivery (COD) for regular cart products',
                'UPI payments where available',
                'Enquiry / matched products: UPI only (COD is not available)',
                'Customers are responsible for ensuring payment information and transaction details are accurate.',
              ],
            ),
            HelpBlock(
              heading: '7. Order Fulfilment',
              paragraph:
                  'Orders are processed by independent vendors and delivered by delivery partners.',
              bullets: [
                'Vendor preparation time',
                'Traffic conditions',
                'Weather',
                'Operational issues',
                'Other unforeseen circumstances',
                'Lane Cart will make reasonable efforts to keep customers informed about order progress.',
              ],
            ),
            HelpBlock(
              heading: '8. Enquiries & Price Requests',
              paragraph:
                  'Customers may submit product enquiries or price negotiation requests through the application. Submitting an enquiry does not guarantee acceptance of the requested price or product availability.',
            ),
            HelpBlock(
              heading: '8A. Returns, Exchange & Refunds',
              paragraph:
                  'After delivery, within 30 minutes, customers may request help only for damaged products. After 30 minutes, return and exchange options are no longer available:',
              bullets: [
                'Exchange — if the same shop has a similar product in stock.',
                'Return + refund — if the same shop does not have a similar product in stock.',
                'Requests are reviewed by Lane Cart. Cancellation of undelivered orders from the app remains unavailable.',
              ],
            ),
            HelpBlock(
              heading: '9. User Responsibilities',
              paragraph: 'Customers agree to:',
              bullets: [
                'Provide accurate delivery information.',
                'Use the platform responsibly.',
                'Respect vendors and delivery partners.',
                'Not misuse promotional offers.',
                'Not attempt unauthorized access to the platform.',
                'Comply with all applicable laws.',
              ],
            ),
            HelpBlock(
              heading: '10. Prohibited Activities',
              paragraph: 'Customers must not:',
              bullets: [
                'Place fraudulent orders.',
                'Provide false information.',
                'Abuse vendors or delivery personnel.',
                'Use automated tools or bots.',
                'Attempt to compromise platform security.',
                'Engage in unlawful activities using the application.',
                'Violation may result in suspension or permanent termination of the account.',
              ],
            ),
            HelpBlock(
              heading: '11. Limitation of Liability',
              paragraph:
                  'Lane Cart operates as a platform connecting customers, vendors, and delivery partners.',
              bullets: [
                'Vendor pricing errors.',
                'Product quality disputes.',
                'Delays caused by vendors or delivery partners.',
                'Temporary service interruptions.',
                'Losses arising from circumstances beyond our reasonable control.',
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
                  'For assistance regarding these Terms, please contact Lane Cart Support through the Help & Support section of the application.',
            ),
          ],
        ),
        HelpSection(
          title: 'Privacy Policy',
          icon: Icons.privacy_tip_outlined,
          blocks: [
            HelpBlock(
              heading: '1. Introduction',
              paragraph:
                  'Lane Cart values your privacy. This Privacy Policy explains how we collect, use, store, and protect your information when you use the Lane Cart Customer App.',
            ),
            HelpBlock(
              heading: '2. Information We Collect',
              paragraph: 'We may collect the following information:',
            ),
            HelpBlock(
              heading: 'Personal Information',
              bullets: [
                'Name',
                'Mobile number',
                'Email address (if provided)',
                'Password (stored securely in encrypted form)',
              ],
            ),
            HelpBlock(
              heading: 'Account Information',
              bullets: [
                'Login activity',
                'Authentication tokens',
                'Device identifier (for guest shopping)',
                'App version',
              ],
            ),
            HelpBlock(
              heading: 'Order Information',
              bullets: [
                'Order history',
                'Cart items',
                'Wishlist',
                'Delivery addresses',
                'Payment method',
                'Order status',
              ],
            ),
            HelpBlock(
              heading: 'Payment Information',
              paragraph: 'For UPI payments, we may collect:',
              bullets: [
                'Payment confirmation',
                'UPI transaction reference (if applicable)',
                'Lane Cart does not store your UPI PIN or banking credentials.',
              ],
            ),
            HelpBlock(
              heading: 'Photos (Product Enquiries)',
              paragraph:
                  'If you submit a product enquiry, you may attach one photo from your camera or gallery. We use this photo only to identify and source the product you requested. Photos are not used for advertising, facial recognition, or any purpose outside enquiry fulfilment. Camera and gallery access is optional — you choose when to grant it, and you may use gallery only if you prefer not to use the camera.',
            ),
            HelpBlock(
              heading: '3. How We Use Your Information',
              paragraph: 'Your information is used to:',
              bullets: [
                'Create and manage your account.',
                'Process orders.',
                'Deliver products.',
                'Provide order tracking.',
                'Save your cart and wishlist.',
                'Improve platform performance.',
                'Provide customer support.',
                'Detect fraud and prevent misuse.',
                'Comply with legal obligations.',
              ],
            ),
            HelpBlock(
              heading: '4. Guest Shopping',
              paragraph:
                  'Customers may browse and shop without creating an account. In guest mode, certain information such as your device identifier may be used to temporarily maintain your cart and wishlist. If you later create or sign in to an account, this information may be associated with your account to provide a seamless experience.',
            ),
            HelpBlock(
              heading: '5. Sharing of Information',
              paragraph: 'We may share limited information with:',
              bullets: [
                'Vendors (to process your order)',
                'Delivery partners (to complete delivery)',
                'Service providers supporting platform operations',
                'Government authorities where required by law',
                'We do not sell your personal information to third parties.',
              ],
            ),
            HelpBlock(
              heading: '6. Device Permissions',
              paragraph:
                  'The Lane Cart Customer app may request the following permissions:',
              bullets: [
                'Internet — to load products, place orders, and sync your account.',
                'Camera — only when you choose to take a photo for a product enquiry (optional).',
                'Photos / gallery — only when you choose to attach an existing image to a product enquiry (optional).',
                'The app does not request access to your GPS, contacts, microphone, SMS, or calendar.',
              ],
            ),
            HelpBlock(
              heading: '7. Location Information',
              paragraph:
                  'Lane Cart does not access your device GPS. Delivery uses addresses you save in the app (street, landmark, city, pincode). You may also choose a market area (for example Aminabad) as text when browsing. You can edit or remove saved addresses anytime from your profile.',
            ),
            HelpBlock(
              heading: '8. Data Security',
              paragraph:
                  'We use reasonable technical and organizational measures to protect your information, including secure authentication and encrypted password storage. However, no method of electronic storage or internet transmission is completely secure.',
            ),
            HelpBlock(
              heading: '9. Data Retention',
              paragraph: 'We retain customer information:',
              bullets: [
                'While your account remains active.',
                'As necessary to fulfill orders.',
                'To resolve disputes.',
                'To comply with legal obligations.',
                'For fraud prevention and security purposes.',
              ],
            ),
            HelpBlock(
              heading: '10. Your Rights',
              paragraph: 'Subject to applicable law, you may:',
              bullets: [
                'Access your account information.',
                'Update personal details.',
                'Manage saved addresses.',
                'Request correction of inaccurate information.',
                'Request account deletion.',
                'Contact customer support regarding your data.',
                'Some records may be retained where legally required.',
              ],
            ),
            HelpBlock(
              heading: '11. Account Deletion',
              paragraph:
                  'Customers may request deletion of their Lane Cart account through the application or by contacting Lane Cart Support. Certain order, payment, and transaction records may be retained for legal, accounting, fraud prevention, or dispute resolution purposes.',
            ),
            HelpBlock(
              heading: "12. Children's Privacy",
              paragraph:
                  'The Lane Cart Customer App is not intended for children under the age of 18 without parental or guardian supervision.',
            ),
            HelpBlock(
              heading: '13. Changes to this Privacy Policy',
              paragraph:
                  'Lane Cart may update this Privacy Policy from time to time. The latest version will always be available within the application.',
            ),
            HelpBlock(
              heading: '14. Contact Us',
              paragraph:
                  'If you have any questions regarding this Privacy Policy or your personal information, please contact Lane Cart Support through the Help & Support section of the Lane Cart Customer App.',
            ),
          ],
        ),
      ];
}
