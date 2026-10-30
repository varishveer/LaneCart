import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/enquiry/enquiry_order_store.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/enquiry_mock_data.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';

class EnquiryOrderSuccessScreen extends StatelessWidget {
  const EnquiryOrderSuccessScreen({
    super.key,
    required this.enquiry,
    required this.order,
  });

  final EnquiryItem enquiry;
  final EnquiryOrder order;

  static Future<void> open(
    BuildContext context, {
    required EnquiryItem enquiry,
    required EnquiryOrder order,
  }) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: EnquiryOrderSuccessScreen(enquiry: enquiry, order: order),
      ),
    );
  }

  String _formatPrice(int price) {
    final str = price.toString();
    if (str.length <= 3) return str;
    return '${str.substring(0, str.length - 3)},${str.substring(str.length - 3)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final marketShort = order.market.split(',').first.trim();

    return AppPageBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Material(
                    color: AppColors.white,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Icon(
                          Icons.close_rounded,
                          color: AppColors.primaryPurple,
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8FAF3), Color(0xFFD6F0FF)],
                    ),
                    boxShadow: AppSurfaces.softLiftRoundTinted(
                      AppColors.primaryPurple,
                    ),
                  ),
                  child: const Icon(
                    Icons.inventory_2_outlined,
                    size: 44,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  s.enquiryOrderPlacedTitle,
                  textAlign: TextAlign.center,
                  style: AppTheme.headingSerif(
                    size: 28,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  s.brandWillConfirmNextDayDelivery(AppBrand.name, marketShort),
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 14, height: 1.45),
                ),
                const SizedBox(height: 22),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFE2EBF3)),
                    boxShadow: AppSurfaces.softLift,
                  ),
                  child: Column(
                    children: [
                      Text(s.orderReferenceLabel, style: AppTheme.body(size: 12)),
                      const SizedBox(height: 4),
                      Text(
                        order.id,
                        style: AppTheme.body(
                          size: 18,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        enquiry.productName,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          size: 14,
                          color: AppColors.textDark,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.orderQtyPriceEnquiryLabel(
                          order.quantity,
                          _formatPrice(order.price),
                          enquiry.id,
                        ),
                        style: AppTheme.body(size: 12.5),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                PremiumButton(
                  label: s.done,
                  expanded: true,
                  showArrow: false,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
