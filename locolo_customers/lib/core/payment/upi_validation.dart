import '../l10n/app_strings.dart';
import '../l10n/locale_controller.dart';

/// UPI VPA (Virtual Payment Address) validation.
class UpiValidation {
  const UpiValidation._();

  static AppStrings get _s => AppStrings(LocaleController.instance.language);

  static final _vpaPattern = RegExp(
    r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-_]{1,63}$',
  );

  static String normalize(String? value) => (value ?? '').trim().toLowerCase();

  static bool isValid(String? value) => _vpaPattern.hasMatch(normalize(value));

  static String? validationError(String? value) {
    final s = _s;
    final vpa = normalize(value);
    if (vpa.isEmpty) return s.enterYourUpiId;
    if (!vpa.contains('@')) return s.upiIdShouldLookLike;
    if (!_vpaPattern.hasMatch(vpa)) {
      return s.enterValidUpiIdExample;
    }
    return null;
  }
}
