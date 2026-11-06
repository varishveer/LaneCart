/// Lane Cart customer app policy settings.
class AppConfig {
  const AppConfig._();

  /// Same-day delivery model — customers cannot cancel orders from the app.
  static const bool customerCanCancel = false;

  static const String deliveryModel = 'same_day';

  /// Orders at or above this product subtotal get free delivery.
  static const int freeDeliveryMinSubtotal = 1499;

  /// Delivery fee when product subtotal is below [freeDeliveryMinSubtotal].
  static const int deliveryFeeInr = 50;

  /// Adding at least this many products/items gets free delivery.
  static const int freeDeliveryMinItems = 3;

  /// Legacy field kept for backwards compatibility.
  @Deprecated('Use freeDeliveryMinItems')
  static const int firstOrdersFreeDeliveryCount = 0;

  /// Flat platform fee — server checkout charges apply instead (admin panel).
  static const int platformFeeAmount = 0;

  /// Additional charges — loaded from server checkout quote.
  static const int otherChargesAmount = 0;

  /// Live support helplines (Indian 10-digit). Either number can be used.
  static const List<String> supportPhones = [
    '8112574997',
    '8707888932',
  ];

  static const String supportEmail = 'support@lanecart.in';

  /// Public legal pages (Customers Backend on VPS IP).
  /// Override at build time if your API host differs, e.g.
  /// `--dart-define=LEGAL_BASE_URL=http://72.61.253.19:9100`
  static const String legalBaseUrl = String.fromEnvironment(
    'LEGAL_BASE_URL',
    defaultValue: 'https://indigo-skunk-821870.hostingersite.com',
  );

  static String get privacyPolicyUrl => '$legalBaseUrl/privacy';
  static String get termsOfServiceUrl => '$legalBaseUrl/terms';
}
