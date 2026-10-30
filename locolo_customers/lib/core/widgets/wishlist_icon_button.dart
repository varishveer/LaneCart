import 'package:flutter/material.dart';

import '../motion/fade_slide_page_route.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../wishlist/wishlist_store.dart';
import '../widgets/app_surfaces.dart';
import '../../features/profile/wishlist_screen.dart';

/// Opens wishlist; shows saved-count badge.
class WishlistIconButton extends StatelessWidget {
  const WishlistIconButton({super.key, this.size = 42});

  final double size;

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(page: const WishlistScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = WishlistStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final count = store.count;
        return CircleIconShell(
          size: size,
          onTap: () => open(context),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                count > 0
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: size * 0.48,
                color: count > 0
                    ? const Color(0xFFE11D48)
                    : AppColors.primaryPurple,
              ),
              if (count > 0)
                Positioned(
                  top: 4,
                  right: 4,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: AppColors.neonPurple,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppColors.white, width: 1.5),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        size: 9,
                        color: AppColors.white,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
