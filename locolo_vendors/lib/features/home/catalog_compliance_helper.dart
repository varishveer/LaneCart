import 'package:flutter/material.dart';

import 'home_service.dart';
import 'models/catalog_compliance.dart';
import 'widgets/catalog_limit_exceeded_dialog.dart';

class CatalogComplianceHelper {
  CatalogComplianceHelper({HomeService? homeService})
      : _homeService = homeService ?? HomeService();

  final HomeService _homeService;

  Future<CatalogCompliance> fetchCompliance() async {
    final data = await _homeService.fetchHome();
    final raw = data['catalogCompliance'] as Map<String, dynamic>?;
    return CatalogCompliance.fromJson(raw);
  }

  Future<void> maybeShowDialog(
    BuildContext context, {
    VoidCallback? onGoToInventory,
  }) async {
    final compliance = await fetchCompliance();
    if (!context.mounted || compliance.isCompliant) return;
    await showCatalogLimitExceededDialog(
      context,
      compliance: compliance,
      onGoToInventory: onGoToInventory,
    );
  }
}
