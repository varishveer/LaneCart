/// Lane Cart delivery partner support contacts (same as customer/vendor apps).
abstract final class AppConfig {
  static const List<String> supportPhones = [
    '8112574997',
    '8707888932',
  ];

  static const String supportEmail = 'support@lanecart.in';

  static const String supportHours = '9:00 AM – 9:00 PM';

  static String displayPhone(String digits) {
    final d = digits.replaceAll(RegExp(r'\D'), '');
    if (d.length == 10) {
      return '+91 ${d.substring(0, 5)} ${d.substring(5)}';
    }
    return digits;
  }
}
