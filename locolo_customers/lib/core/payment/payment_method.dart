import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';

/// Checkout payment options shown after cart review.
enum PaymentMethod {
  cod,
  upi,
}

extension PaymentMethodX on PaymentMethod {
  String get id {
    switch (this) {
      case PaymentMethod.cod:
        return 'cod';
      case PaymentMethod.upi:
        return 'upi';
    }
  }

  /// Localized display title. Pass `context.s` (or an [AppStrings] built from
  /// [LocaleController.instance]) from the call site.
  String title(AppStrings s) {
    switch (this) {
      case PaymentMethod.cod:
        return s.codTitle;
      case PaymentMethod.upi:
        return s.upiTitle;
    }
  }

  /// Localized subtitle. See [title] for how to obtain [AppStrings].
  String subtitle(AppStrings s) {
    switch (this) {
      case PaymentMethod.cod:
        return s.codSubtitle;
      case PaymentMethod.upi:
        return s.upiSubtitle;
    }
  }

  IconData get icon {
    switch (this) {
      case PaymentMethod.cod:
        return Icons.payments_outlined;
      case PaymentMethod.upi:
        return Icons.account_balance_wallet_outlined;
    }
  }

  static PaymentMethod? fromId(String? raw) {
    final value = raw?.trim().toLowerCase();
    if (value == null || value.isEmpty) return null;
    for (final method in PaymentMethod.values) {
      if (method.id == value) return method;
    }
    return null;
  }
}
