import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../auth/login_screen.dart';

void showLoginToContinueDialog(BuildContext context) {
  final s = context.s;
  showPremiumDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        s.loginToContinue,
        style: AppTheme.headingSerif(size: 20),
      ),
      content: Text(
        s.loginToChoosePlan,
        style: AppTheme.body(size: 14, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            s.cancel,
            style: AppTheme.body(
              size: 14,
              color: AppColors.textGray,
              weight: FontWeight.w600,
            ),
          ),
        ),
        PremiumButton(
          label: s.login,
          size: PremiumButtonSize.compact,
          onPressed: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).push(
              SmoothPageRoute(page: const LoginScreen()),
            );
          },
        ),
      ],
    ),
  );
}

class LandingPricing extends StatelessWidget {
  const LandingPricing({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(
            s.choosePathSuccess,
            textAlign: TextAlign.center,
            style: AppTheme.headingSerif(size: 21),
          ),
          const SizedBox(height: 5),
          Text(
            s.selectPlanFits,
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 11.5, height: 1.35),
          ),
          const SizedBox(height: 12),
          const _BasicPlanCard(),
          const SizedBox(height: 8),
          const _StandardPlanCard(),
          const SizedBox(height: 8),
          const _GoldPlanCard(),
        ],
      ),
    );
  }
}

class _BasicPlanCard extends StatelessWidget {
  const _BasicPlanCard();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return _PlanCardShell(
      backgroundColor: AppColors.yellowBadge.withValues(alpha: 0.12),
      borderColor: AppColors.yellow.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.basicPlan,
            style: AppTheme.headingSerif(
              size: 19,
              color: AppColors.primaryPurple,
            ),
          ),
          const SizedBox(height: 2),
          _PriceLabel(amount: '₹149/-', suffix: s.perMonth),
          const SizedBox(height: 6),
          ...s.basicPlanFeatures.map(
            (f) => _FeatureRow(
              text: f,
              iconColor: AppColors.goldBrown,
              textColor: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 10),
          _PlanCtaButton(
            planName: s.basicPlan,
            outlined: true,
            onPressed: () => showLoginToContinueDialog(context),
          ),
        ],
      ),
    );
  }
}

class _StandardPlanCard extends StatelessWidget {
  const _StandardPlanCard();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.lavender,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.primaryPurple.withValues(alpha: 0.22),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryPurple.withValues(alpha: 0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.standardPlan,
                style: AppTheme.headingSerif(
                  size: 19,
                  color: AppColors.primaryPurple,
                ),
              ),
              const SizedBox(height: 2),
              _PriceLabel(amount: '₹249/-', suffix: s.perMonth),
              const SizedBox(height: 6),
              ...s.standardPlanFeatures.map(
                (f) => _FeatureRow(
                  text: f,
                  iconColor: AppColors.goldBrown,
                  textColor: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              _PlanCtaButton(
                planName: s.standardPlan,
                onPressed: () => showLoginToContinueDialog(context),
              ),
            ],
          ),
        ),
        Positioned(
          top: -9,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.yellow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                s.bestBadge,
                style: AppTheme.body(
                  size: 9,
                  color: AppColors.primaryPurpleDark,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GoldPlanCard extends StatelessWidget {
  const _GoldPlanCard();

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryPurple,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.goldPlan,
            style: AppTheme.headingSerif(size: 19, color: AppColors.white),
          ),
          const SizedBox(height: 2),
          _PriceLabel(
            amount: '₹349/-',
            suffix: s.perMonth,
            light: true,
          ),
          const SizedBox(height: 6),
          ...s.goldPlanFeatures.map(
            (f) => _FeatureRow(
              text: f,
              iconColor: AppColors.yellow,
              textColor: AppColors.white.withValues(alpha: 0.92),
            ),
          ),
          const SizedBox(height: 10),
          _PlanCtaButton(
            planName: s.goldPlan,
            backgroundColor: AppColors.yellow,
            foregroundColor: AppColors.primaryPurpleDark,
            onPressed: () => showLoginToContinueDialog(context),
          ),
        ],
      ),
    );
  }
}

class _PlanCtaButton extends StatelessWidget {
  const _PlanCtaButton({
    required this.planName,
    required this.onPressed,
    this.outlined = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String planName;
  final VoidCallback onPressed;
  final bool outlined;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final label = context.s.getPlan(planName);

    if (outlined || backgroundColor != null || foregroundColor != null) {
      final fillColor = outlined
          ? AppColors.white
          : (backgroundColor ?? AppColors.primaryPurple);
      final textColor = outlined
          ? AppColors.primaryPurple
          : (foregroundColor ?? AppColors.white);

      return SizedBox(
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: BorderRadius.circular(24),
            border: outlined
                ? Border.all(color: AppColors.primaryPurple, width: 1.5)
                : null,
            boxShadow: [
              BoxShadow(
                color: outlined
                    ? AppColors.primaryPurple.withValues(alpha: 0.14)
                    : fillColor.withValues(alpha: 0.26),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          size: 15,
                          color: textColor,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: textColor,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return PremiumButton(
      label: label,
      expanded: true,
      borderRadius: 24,
      onPressed: onPressed,
    );
  }
}

class _PriceLabel extends StatelessWidget {
  const _PriceLabel({
    required this.amount,
    required this.suffix,
    this.light = false,
    this.amountColor,
    this.suffixColor,
  });

  final String amount;
  final String suffix;
  final bool light;
  final Color? amountColor;
  final Color? suffixColor;

  @override
  Widget build(BuildContext context) {
    final resolvedAmountColor = amountColor ??
        (light ? AppColors.white : AppColors.primaryPurple);
    final resolvedSuffixColor = suffixColor ??
        (light
            ? AppColors.white.withValues(alpha: 0.8)
            : AppColors.textGray);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AppTheme.numberText(
          amount,
          size: 28,
          color: resolvedAmountColor,
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            suffix,
            style: AppTheme.body(size: 11, color: resolvedSuffixColor),
          ),
        ),
      ],
    );
  }
}

class _PlanCardShell extends StatelessWidget {
  const _PlanCardShell({
    required this.child,
    required this.borderColor,
    this.borderWidth = 1,
    this.backgroundColor = AppColors.white,
  });

  final Widget child;
  final Color borderColor;
  final double borderWidth;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: child,
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.text,
    this.iconColor = AppColors.primaryPurple,
    this.textColor = AppColors.textGray,
  });

  final String text;
  final Color iconColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, size: 15, color: iconColor),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: AppTheme.body(size: 11.5, color: textColor, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}
