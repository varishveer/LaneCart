enum AppLanguage {
  hindi,
  hinglish,
  english;

  String get code => switch (this) {
        AppLanguage.hindi => 'hi',
        AppLanguage.hinglish => 'hinglish',
        AppLanguage.english => 'en',
      };

  String get nativeLabel => switch (this) {
        AppLanguage.hindi => 'हिन्दी',
        AppLanguage.hinglish => 'Hinglish',
        AppLanguage.english => 'English',
      };

  String get subtitle => switch (this) {
        AppLanguage.hindi => 'पूरा ऐप हिन्दी में',
        AppLanguage.hinglish => 'Hindi + English mix',
        AppLanguage.english => 'Continue in English',
      };

  static AppLanguage fromCode(String? code) {
    return switch (code) {
      'hi' || 'hindi' => AppLanguage.hindi,
      'hinglish' => AppLanguage.hinglish,
      _ => AppLanguage.english,
    };
  }
}
