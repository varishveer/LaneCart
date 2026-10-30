import 'package:flutter/material.dart';

import '../cart/cart_store.dart';
import '../motion/fade_slide_page_route.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/app_surfaces.dart';
import '../../features/cart/cart_screen.dart';

/// Opens cart; shows live item-count badge.
class CartIconButton extends StatelessWidget {
  const CartIconButton({super.key, this.size = 42});

  final double size;

  static Future<void> open(BuildContext context) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(page: const CartScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = CartStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final count = store.itemCount;
        return CircleIconShell(
          size: size,
          onTap: () => open(context),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                size: size * 0.48,
                color: AppColors.primaryPurple,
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
