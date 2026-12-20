import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageService {
  LanguageService();

  static const String _languageKey = 'app_language';

  Future<Locale> loadLanguage() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString(_languageKey);

    if (languageCode == 'bn') {
      return const Locale('bn');
    }

    return const Locale('en');
  }

  Future<void> saveLanguage(Locale locale) async {
    if (locale.languageCode != 'bn' && locale.languageCode != 'en') {
      throw ArgumentError('Unsupported language');
    }

    final preferences = await SharedPreferences.getInstance();

    final saved = await preferences.setString(
      _languageKey,
      locale.languageCode,
    );

    if (!saved) {
      throw StateError('Language preference could not be saved');
    }
  }
}
