import 'package:flutter/material.dart';

import '../auth/sign_in_required_dialog.dart';
import '../l10n/l10n_scope.dart';
import '../mock/home_mock_data.dart';
import '../theme/app_colors.dart';
import '../wishlist/wishlist_store.dart';
import 'app_surfaces.dart';

/// Toggles a product in/out of the local wishlist.
class ProductHeartButton extends StatelessWidget {
  const ProductHeartButton({
    super.key,
    required this.product,
    this.size = 42,
    this.iconSize = 22,
    this.frosted = false,
  });

  final HomeProduct product;
  final double size;
  final double iconSize;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final store = WishlistStore.instance;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final liked = store.contains(product);
        return CircleIconShell(
          size: size,
          elevation: frosted ? 2 : 2.5,
          color: frosted
              ? AppColors.white.withValues(alpha: 0.92)
              : AppColors.white,
          onTap: () async {
            final liked = store.contains(product);
            if (!liked && !await ensureSignedIn(context)) return;
            final added = await store.toggle(product);
            if (!context.mounted) return;
            final s = context.s;
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                backgroundColor: AppColors.primaryPurple,
                duration: const Duration(milliseconds: 1400),
                content: Text(
                  added ? s.addedToWishlist : s.removedFromWishlist,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            );
          },
          child: Icon(
            liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: iconSize,
            color: liked
                ? const Color(0xFFE11D48)
                : AppColors.primaryPurple,
          ),
        );
      },
    );
  }
}
