import 'package:flutter/material.dart';

class UpiAppOption {
  const UpiAppOption({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.color,
  });

  final String id;
  final String name;
  final String shortLabel;
  final Color color;

  /// Online UPI checkout — Google Pay only.
  static const List<UpiAppOption> all = [
    UpiAppOption(
      id: 'gpay',
      name: 'Google Pay',
      shortLabel: 'GPay',
      color: Color(0xFF4285F4),
    ),
  ];

  static UpiAppOption get googlePay => all.first;

  static UpiAppOption? byId(String? id) {
    if (id == null) return null;
    for (final app in all) {
      if (app.id == id) return app;
    }
    return null;
  }
}
