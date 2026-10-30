import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';

enum EnquiryStatus {
  searching,
  found,
  notFound,
}

class EnquiryUpdate {
  const EnquiryUpdate({
    required this.title,
    required this.note,
    required this.at,
  });

  final String title;
  final String note;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'title': title,
        'note': note,
        'at': at.toIso8601String(),
      };

  factory EnquiryUpdate.fromJson(Map<String, dynamic> json) {
    return EnquiryUpdate(
      title: json['title']?.toString() ?? '',
      note: json['note']?.toString() ?? '',
      at: DateTime.tryParse(json['at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class EnquiryItem {
  const EnquiryItem({
    required this.id,
    required this.productName,
    required this.description,
    required this.status,
    required this.submittedAt,
    this.market = 'Aminabad, Lucknow',
    this.photoPath,
    this.responseNote,
    this.accentColor,
    this.updates = const [],
    this.orderPrice,
    this.orderMatchNote,
  });

  final String id;
  final String productName;
  final String description;
  final EnquiryStatus status;
  final DateTime submittedAt;
  final String market;
  final String? photoPath;
  final String? responseNote;
  final Color? accentColor;
  final List<EnquiryUpdate> updates;
  /// Price confirmed when enquiry match is found (enquiry-only checkout).
  final int? orderPrice;
  final String? orderMatchNote;

  bool get canRequestOrder =>
      status == EnquiryStatus.found && orderPrice != null && orderPrice! > 0;

  String get orderBlockedReason {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      EnquiryStatus.searching => s.enquiryBlockedSearching,
      EnquiryStatus.notFound => s.enquiryBlockedNotFound,
      EnquiryStatus.found => orderPrice == null || orderPrice! <= 0
          ? s.enquiryBlockedPriceNotConfirmed
          : '',
    };
  }

  /// Primary tracking message shown on enquiry cards and details.
  String get trackingMessage {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      EnquiryStatus.searching =>
        s.enquiryTrackingSearching(market.split(',').first.trim()),
      EnquiryStatus.found => orderPrice != null && orderPrice! > 0
          ? s.enquiryTrackingFoundPriced(orderPrice!)
          : s.enquiryTrackingFoundUnpriced,
      EnquiryStatus.notFound => s.enquiryTrackingNotFound,
    };
  }

  String get apologyMessage {
    final s = AppStrings(LocaleController.instance.language);
    return s.enquiryApologyMessage(market.split(',').first.trim());
  }

  String get statusLabel {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      EnquiryStatus.searching => s.enquiryStatusSearchingMarket,
      EnquiryStatus.found => s.enquiryStatusFoundInMarket,
      EnquiryStatus.notFound => s.enquiryStatusNotAvailable,
    };
  }

  String get statusHint {
    final s = AppStrings(LocaleController.instance.language);
    return switch (status) {
      EnquiryStatus.searching => s.enquiryHintCheckingMarket,
      EnquiryStatus.found => s.enquiryHintMatchFound,
      EnquiryStatus.notFound => s.enquiryHintNoMatch,
    };
  }

  EnquiryItem copyWith({
    String? id,
    String? productName,
    String? description,
    EnquiryStatus? status,
    DateTime? submittedAt,
    String? market,
    String? photoPath,
    String? responseNote,
    Color? accentColor,
    List<EnquiryUpdate>? updates,
    int? orderPrice,
    String? orderMatchNote,
  }) {
    return EnquiryItem(
      id: id ?? this.id,
      productName: productName ?? this.productName,
      description: description ?? this.description,
      status: status ?? this.status,
      submittedAt: submittedAt ?? this.submittedAt,
      market: market ?? this.market,
      photoPath: photoPath ?? this.photoPath,
      responseNote: responseNote ?? this.responseNote,
      accentColor: accentColor ?? this.accentColor,
      updates: updates ?? this.updates,
      orderPrice: orderPrice ?? this.orderPrice,
      orderMatchNote: orderMatchNote ?? this.orderMatchNote,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'productName': productName,
        'description': description,
        'status': status.name,
        'submittedAt': submittedAt.toIso8601String(),
        'market': market,
        'photoPath': photoPath,
        'responseNote': responseNote,
        'accentColor': accentColor?.toARGB32(),
        'updates': updates.map((item) => item.toJson()).toList(),
        'orderPrice': orderPrice,
        'orderMatchNote': orderMatchNote,
      };

  factory EnquiryItem.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'searching';
    final status = EnquiryStatus.values.firstWhere(
      (item) => item.name == statusName,
      orElse: () => EnquiryStatus.searching,
    );
    final updates = (json['updates'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((row) => EnquiryUpdate.fromJson(Map<String, dynamic>.from(row)))
        .toList();

    return EnquiryItem(
      id: json['id']?.toString() ?? 'ENQ',
      productName: json['productName']?.toString() ?? 'Product enquiry',
      description: json['description']?.toString() ?? '',
      status: status,
      submittedAt:
          DateTime.tryParse(json['submittedAt']?.toString() ?? '') ??
              DateTime.now(),
      market: json['market']?.toString() ?? 'Aminabad, Lucknow',
      photoPath: json['photoPath']?.toString(),
      responseNote: json['responseNote']?.toString(),
      accentColor: json['accentColor'] == null
          ? null
          : Color((json['accentColor'] as num).toInt()),
      updates: updates,
      orderPrice: (json['orderPrice'] as num?)?.toInt(),
      orderMatchNote: json['orderMatchNote']?.toString(),
    );
  }
}

abstract final class EnquiryMockData {
  static const market = 'Aminabad, Lucknow';

  static const howItWorks = [
    (
      icon: Icons.add_a_photo_outlined,
      title: 'Upload photo',
      subtitle: 'Share a clear picture of what you need.',
    ),
    (
      icon: Icons.edit_note_outlined,
      title: 'Add details',
      subtitle: 'Color, size, material, or style notes.',
    ),
    (
      icon: Icons.send_rounded,
      title: 'Submit request',
      subtitle: 'Lane Cart receives your enquiry instantly.',
    ),
    (
      icon: Icons.manage_search_rounded,
      title: 'We search market',
      subtitle: 'Local shops in your market are checked.',
    ),
    (
      icon: Icons.inventory_2_outlined,
      title: 'Match & order',
      subtitle: 'If found, confirm price and request delivery.',
    ),
  ];

  static final pastEnquiries = [
    EnquiryItem(
      id: 'ENQ-1042',
      productName: 'White Chikankari Kurta',
      description: 'Cotton kurta with pearl work, size M',
      status: EnquiryStatus.found,
      submittedAt: DateTime(2026, 7, 5, 14, 30),
      market: market,
      responseNote:
          'Available in white and off-white. Same-day enquiry confirmed.',
      accentColor: Color(0xFFE8D9FF),
      orderPrice: 1299,
      orderMatchNote: 'Cotton chikankari kurta with pearl work, size M',
      updates: [
        EnquiryUpdate(
          title: 'Enquiry received',
          note: 'Your request was logged successfully.',
          at: DateTime(2026, 7, 5, 14, 30),
        ),
        EnquiryUpdate(
          title: 'Market search started',
          note: 'Checking Chikan and Embroidery options in Aminabad.',
          at: DateTime(2026, 7, 5, 15, 10),
        ),
        EnquiryUpdate(
          title: 'Match found',
          note: 'A similar white chikankari kurta is available.',
          at: DateTime(2026, 7, 5, 17, 45),
        ),
      ],
    ),
    EnquiryItem(
      id: 'ENQ-1038',
      productName: 'Brass Diya Set',
      description: 'Traditional brass diya set of 5 pieces',
      status: EnquiryStatus.searching,
      submittedAt: DateTime(2026, 7, 6, 10, 15),
      market: market,
      responseNote: 'Checking handicraft options in Aminabad.',
      accentColor: Color(0xFFFFF0D6),
      updates: [
        EnquiryUpdate(
          title: 'Enquiry received',
          note: 'Your request was logged successfully.',
          at: DateTime(2026, 7, 6, 10, 15),
        ),
        EnquiryUpdate(
          title: 'Market search started',
          note: 'Looking through Decorative Items listings.',
          at: DateTime(2026, 7, 6, 11, 5),
        ),
      ],
    ),
    EnquiryItem(
      id: 'ENQ-1031',
      productName: 'Designer Potli Bag',
      description: 'Gold zari potli for wedding, medium size',
      status: EnquiryStatus.notFound,
      submittedAt: DateTime(2026, 7, 3, 18, 45),
      market: market,
      responseNote:
          'No exact match found. Similar styles available on request.',
      accentColor: Color(0xFFFFE8F0),
      updates: [
        EnquiryUpdate(
          title: 'Enquiry received',
          note: 'Your request was logged successfully.',
          at: DateTime(2026, 7, 3, 18, 45),
        ),
        EnquiryUpdate(
          title: 'Market search completed',
          note: 'No exact potli match was found this time.',
          at: DateTime(2026, 7, 4, 12, 20),
        ),
      ],
    ),
  ];
}
