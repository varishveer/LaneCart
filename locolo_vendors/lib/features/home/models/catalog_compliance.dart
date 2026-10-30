import '../../../core/l10n/app_strings.dart';

class CatalogComplianceIssue {
  const CatalogComplianceIssue({
    required this.type,
    this.categoryName,
    required this.current,
    required this.allowed,
    required this.excess,
  });

  final String type;
  final String? categoryName;
  final int current;
  final int allowed;
  final int excess;

  factory CatalogComplianceIssue.fromJson(Map<String, dynamic> json) {
    return CatalogComplianceIssue(
      type: json['type']?.toString() ?? '',
      categoryName: json['categoryName']?.toString(),
      current: (json['current'] as num?)?.toInt() ?? 0,
      allowed: (json['allowed'] as num?)?.toInt() ?? 0,
      excess: (json['excess'] as num?)?.toInt() ?? 0,
    );
  }

  String summaryFor(AppStrings s) {
    if (type == 'productsTotal') {
      return s.removeExcessProductsAllowed(excess, current, allowed);
    }
    if (type == 'categories') {
      return s.removeExcessCategoriesAllowed(excess, current, allowed);
    }
    if (type == 'productsPerCategory' && categoryName != null) {
      return s.removeExcessFromCategory(
        excess,
        categoryName!,
        current,
        allowed,
      );
    }
    return s.catalogLimitExceeded;
  }
}

class CatalogCompliance {
  const CatalogCompliance({
    this.isCompliant = true,
    this.planLabel = 'Standard',
    this.message,
    this.issues = const [],
  });

  final bool isCompliant;
  final String planLabel;
  final String? message;
  final List<CatalogComplianceIssue> issues;

  factory CatalogCompliance.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const CatalogCompliance();
    final issuesRaw = json['issues'] as List<dynamic>? ?? [];
    return CatalogCompliance(
      isCompliant: json['isCompliant'] == true,
      planLabel: json['planLabel']?.toString() ?? 'Standard',
      message: json['message']?.toString(),
      issues: issuesRaw
          .whereType<Map>()
          .map(
            (item) => CatalogComplianceIssue.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }
}
