import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';

class LocaleController extends ChangeNotifier {
  LocaleController._();

  static final LocaleController instance = LocaleController._();

  static const _languageKey = 'lane_cart_app_language';
  static const _chosenKey = 'lane_cart_app_language_chosen';

  AppLanguage _language = AppLanguage.english;
  bool _hasChosen = false;
  bool _loaded = false;

  AppLanguage get language => _language;
  bool get hasChosenLanguage => _hasChosen;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _hasChosen = prefs.getBool(_chosenKey) ?? false;
    _language = AppLanguage.fromCode(prefs.getString(_languageKey));
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLanguage(
    AppLanguage language, {
    bool markChosen = true,
  }) async {
    _language = language;
    if (markChosen) _hasChosen = true;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language.code);
    if (markChosen) {
      await prefs.setBool(_chosenKey, true);
    }
  }
}
