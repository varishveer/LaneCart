import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';

/// Opens public Privacy / Terms pages in the system browser.
abstract final class LegalLinks {
  static Future<bool> openPrivacy() => _open(AppConfig.privacyPolicyUrl);

  static Future<bool> openTerms() => _open(AppConfig.termsOfServiceUrl);

  static Future<bool> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
