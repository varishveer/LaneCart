enum AppLanguage {
  english,
  hinglish,
  hindi;

  String get code => switch (this) {
        AppLanguage.english => 'en',
        AppLanguage.hinglish => 'hinglish',
        AppLanguage.hindi => 'hi',
      };

  String get nativeLabel => switch (this) {
        AppLanguage.english => 'English',
        AppLanguage.hinglish => 'Hinglish',
        AppLanguage.hindi => 'हिन्दी',
      };

  String get subtitle => switch (this) {
        AppLanguage.english => 'Continue in English',
        AppLanguage.hinglish => 'Hindi + English mix',
        AppLanguage.hindi => 'पूरा ऐप हिन्दी में',
      };

  static AppLanguage fromCode(String? code) {
    return switch (code) {
      'hi' => AppLanguage.hindi,
      'hinglish' => AppLanguage.hinglish,
      _ => AppLanguage.english,
    };
  }
}
