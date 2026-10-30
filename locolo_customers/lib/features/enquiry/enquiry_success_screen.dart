import 'package:flutter/material.dart';

import '../../core/brand/app_brand.dart';
import '../../core/l10n/l10n_scope.dart';
import '../../core/mock/enquiry_mock_data.dart';
import '../../core/motion/fade_slide_page_route.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_page_background.dart';
import '../../core/widgets/app_surfaces.dart';
import '../../core/widgets/premium_button.dart';
import 'enquiry_details_screen.dart';

class EnquirySuccessScreen extends StatelessWidget {
  const EnquirySuccessScreen({
    super.key,
    required this.enquiry,
  });

  final EnquiryItem enquiry;

  static Future<void> open(BuildContext context, EnquiryItem enquiry) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: EnquirySuccessScreen(enquiry: enquiry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final marketShort = enquiry.market.split(',').first.trim();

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
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.lavender,
                        Color(0xFFD6F0FF),
                      ],
                    ),
                    boxShadow: AppSurfaces.softLiftRoundTinted(
                      AppColors.primaryPurple,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 46,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  s.weAreOnItTitle,
                  textAlign: TextAlign.center,
                  style: AppTheme.headingSerif(
                    size: 30,
                    color: AppColors.primaryPurple,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  s.brandWillSearchMarketUpdate(AppBrand.name, marketShort),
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
                      Text(
                        s.referenceLabel,
                        style: AppTheme.body(size: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        enquiry.id,
                        style: AppTheme.body(
                          size: 20,
                          color: AppColors.primaryPurple,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lavender.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          enquiry.productName,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            size: 14,
                            color: AppColors.textDark,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                PremiumButton(
                  label: s.viewEnquiryDetailsCta,
                  expanded: true,
                  showArrow: false,
                  icon: Icons.receipt_long_outlined,
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      FadeSlidePageRoute<void>(
                        page: EnquiryDetailsScreen(enquiry: enquiry),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    s.backToEnquiriesCta,
                    style: AppTheme.body(
                      size: 14,
                      color: AppColors.primaryPurple,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
