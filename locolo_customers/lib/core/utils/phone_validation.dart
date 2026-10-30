import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';

/// Indian mobile helpers for customer profile / checkout forms.
class PhoneValidation {
  PhoneValidation._();

  static AppStrings get _s => AppStrings(LocaleController.instance.language);

  /// Digits only (strips spaces, +, -, etc.).
  static String digitsOnly(String? value) {
    if (value == null) return '';
    return value.replaceAll(RegExp(r'\D'), '');
  }

  /// Normalize to a 10-digit Indian mobile when possible.
  /// Accepts optional leading `91` / `0` prefixes.
  static String normalizeIndianMobile(String? value) {
    var digits = digitsOnly(value);
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    return digits;
  }

  /// Valid Indian mobile: exactly 10 digits, starts with 6–9.
  static bool isValidIndianMobile(String? value) {
    final mobile = normalizeIndianMobile(value);
    return RegExp(r'^[6-9]\d{9}$').hasMatch(mobile);
  }

  static String? validationError(String? value) {
    final s = _s;
    final raw = (value ?? '').trim();
    if (raw.isEmpty) return s.enterYourMobileNumber;
    final mobile = normalizeIndianMobile(raw);
    if (mobile.length != 10) {
      return s.enterValid10DigitMobile;
    }
    if (!RegExp(r'^[6-9]').hasMatch(mobile)) {
      return s.mobileShouldStart6789;
    }
    if (!isValidIndianMobile(raw)) {
      return s.enterValid10DigitMobile;
    }
    return null;
  }
}
