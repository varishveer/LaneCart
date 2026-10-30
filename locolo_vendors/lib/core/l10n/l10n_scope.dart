import 'package:flutter/material.dart';

import 'app_language.dart';
import 'app_strings.dart';
import 'locale_controller.dart';

// Re-export so any file that imports `l10n_scope.dart` (the common pattern
// for reaching `context.s`) also gets `AppStringsCatalog`'s extension
// getters/methods in scope — extension members otherwise require the
// declaring library to be imported directly.
export 'app_strings.dart';

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LocaleScope>();
    assert(scope != null, 'LocaleScope not found in widget tree');
    return scope!.notifier!;
  }

  static LocaleController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<LocaleScope>()?.notifier;
  }
}

extension L10nX on BuildContext {
  AppStrings get s {
    final controller =
        LocaleScope.maybeOf(this) ?? LocaleController.instance;
    return AppStrings(controller.language);
  }

  AppLanguage get appLanguage {
    final controller =
        LocaleScope.maybeOf(this) ?? LocaleController.instance;
    return controller.language;
  }

  LocaleController get localeController =>
      LocaleScope.maybeOf(this) ?? LocaleController.instance;
}
