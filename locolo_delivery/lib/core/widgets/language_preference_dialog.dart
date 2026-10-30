import 'package:flutter/material.dart';

import '../l10n/language_picker_dialog.dart';

/// Back-compat entry used by splash. Prefer [showLanguagePreferenceDialog]
/// from `core/l10n/language_picker_dialog.dart` for new code.
Future<void> showLanguagePreferenceDialogLegacy(BuildContext context) {
  return showLanguagePreferenceDialog(context, firstLaunch: true)
      .then((_) {});
}
