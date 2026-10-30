import 'package:flutter/material.dart';

import '../../features/cart/cart_screen.dart';
import '../motion/fade_slide_page_route.dart';

/// Opens the cart as a pushed screen (keeps the shopping screen underneath).
abstract final class CartNavigation {
  static Future<void> openAfterAdd(BuildContext context) {
    return Navigator.of(context).push(
      FadeSlidePageRoute<void>(
        page: const CartScreen(),
      ),
    );
  }
}
