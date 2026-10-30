import 'package:flutter/material.dart';

import '../mock/home_mock_data.dart';

/// Official customer-facing browse categories for Lane Cart.
abstract final class AppCategories {
  static const all = 'All';

  static const chikanAndEmbroidery = 'Chikan and Embroidery';
  static const womensFashion = "Women's Fashion";
  static const toysAndGifts = 'Toys and Gifts';
  static const decorativeItems = 'Decorative Items';
  static const artificialJewelry = 'Artificial Jewelry';

  static const names = [
    chikanAndEmbroidery,
    womensFashion,
    toysAndGifts,
    decorativeItems,
    artificialJewelry,
  ];

  static List<HomeCategory> _dynamicChips = const [
    HomeCategory(name: all, icon: Icons.grid_view_rounded),
    HomeCategory(name: chikanAndEmbroidery, icon: Icons.checkroom_outlined),
    HomeCategory(name: womensFashion, icon: Icons.woman_outlined),
    HomeCategory(name: toysAndGifts, icon: Icons.toys_outlined),
    HomeCategory(name: decorativeItems, icon: Icons.yard_outlined),
    HomeCategory(name: artificialJewelry, icon: Icons.diamond_outlined),
  ];

  static List<HomeCategory> get currentChips => _dynamicChips;

  static List<HomeCategory> get explore => _dynamicChips.where((c) => c.name != all).toList();

  static const chips = [
    HomeCategory(name: all, icon: Icons.grid_view_rounded),
    HomeCategory(name: chikanAndEmbroidery, icon: Icons.checkroom_outlined),
    HomeCategory(name: womensFashion, icon: Icons.woman_outlined),
    HomeCategory(name: toysAndGifts, icon: Icons.toys_outlined),
    HomeCategory(name: decorativeItems, icon: Icons.yard_outlined),
    HomeCategory(name: artificialJewelry, icon: Icons.diamond_outlined),
  ];

  static void setDynamicCategories(List<String> categoryNames) {
    final combinedNames = <String>{
      ...categoryNames,
      ...names,
    }.where((e) => e.trim().isNotEmpty).toList();

    final List<HomeCategory> result = [
      const HomeCategory(name: all, icon: Icons.grid_view_rounded),
    ];

    for (final name in combinedNames) {
      IconData icon = Icons.category_outlined;
      final lower = name.toLowerCase();
      if (lower.contains('chikan') || lower.contains('embroid')) {
        icon = Icons.checkroom_outlined;
      } else if (lower.contains('women') ||
          lower.contains('clothing') ||
          lower.contains('fashion')) {
        icon = Icons.woman_outlined;
      } else if (lower.contains('toy') || lower.contains('gift')) {
        icon = Icons.toys_outlined;
      } else if (lower.contains('decor')) {
        icon = Icons.yard_outlined;
      } else if (lower.contains('jewel') || lower.contains('access')) {
        icon = Icons.diamond_outlined;
      } else if (lower.contains('shoe') || lower.contains('footwear')) {
        icon = Icons.roller_skating_outlined;
      } else if (lower.contains('electric') || lower.contains('device')) {
        icon = Icons.devices_outlined;
      }

      result.add(HomeCategory(name: name, icon: icon));
    }
    _dynamicChips = result;
  }

  /// Maps vendor shop category / product category text → browse category.
  static String normalize(String? raw) {
    final str = (raw ?? '').trim();
    if (str.isEmpty) return decorativeItems;

    for (final chip in _dynamicChips) {
      if (chip.name.toLowerCase() == str.toLowerCase()) {
        return chip.name;
      }
    }
    for (final preset in names) {
      if (preset.toLowerCase() == str.toLowerCase()) {
        return preset;
      }
    }

    final lower = str.toLowerCase();
    if (lower.contains('chikan') ||
        lower.contains('chicken') ||
        lower.contains('embroid')) {
      return chikanAndEmbroidery;
    }
    if (lower.contains('women') ||
        lower.contains('fashion') ||
        lower.contains('clothing') ||
        lower.contains('kurta') ||
        lower.contains('saree') ||
        lower.contains('apparel')) {
      return womensFashion;
    }
    if (lower.contains('toy') || lower.contains('gift')) {
      return toysAndGifts;
    }
    if (lower.contains('jewel') ||
        lower.contains('accessories') ||
        lower.contains('artificial')) {
      return artificialJewelry;
    }
    if (lower.contains('decor') ||
        lower.contains('craft') ||
        lower.contains('handicraft')) {
      return decorativeItems;
    }

    return str;
  }

  static Color colorFor(String category) {
    return switch (category) {
      chikanAndEmbroidery => const Color(0xFFE8F4FF),
      womensFashion => const Color(0xFFF3E8FF),
      toysAndGifts => const Color(0xFFFFF4E5),
      decorativeItems => const Color(0xFFEFFAF3),
      artificialJewelry => const Color(0xFFFFEEF5),
      _ => const Color(0xFFE8F4FF),
    };
  }

  static IconData iconFor(String category) {
    return switch (category) {
      chikanAndEmbroidery => Icons.checkroom_outlined,
      womensFashion => Icons.woman_outlined,
      toysAndGifts => Icons.toys_outlined,
      decorativeItems => Icons.yard_outlined,
      artificialJewelry => Icons.diamond_outlined,
      _ => Icons.shopping_bag_outlined,
    };
  }
}
