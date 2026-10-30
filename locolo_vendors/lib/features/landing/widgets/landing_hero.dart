import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_scope.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_button.dart';
import '../../../core/widgets/staggered_entrance.dart';
import '../../auth/login_screen.dart';

class LandingHero extends StatelessWidget {
  const LandingHero({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.growBusiness,
            style: AppTheme.headingSerif(size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            s.growBusinessBody,
            style: AppTheme.body(size: 12.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          PremiumButton(
            label: s.getStartedNow,
            expanded: true,
            onPressed: () {
              Navigator.of(context).push(
                SmoothPageRoute(page: const LoginScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}
