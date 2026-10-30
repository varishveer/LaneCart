/// Lane Cart vendor app policy / legal settings.
class AppConfig {
  const AppConfig._();

  static const String supportEmail = 'support@lanecart.in';

  /// Public legal pages (same host as Customers Backend / API).
  /// Override at build time, e.g.
  /// `--dart-define=LEGAL_BASE_URL=https://api.lanecart.app`
  static const String legalBaseUrl = String.fromEnvironment(
    'LEGAL_BASE_URL',
    defaultValue: 'https://api.lanecart.app',
  );

  static String get privacyPolicyUrl => '$legalBaseUrl/privacy';
  static String get termsOfServiceUrl => '$legalBaseUrl/terms';
}
