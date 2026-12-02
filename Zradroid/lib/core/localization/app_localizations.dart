import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class AppLocalizations {
  final Locale locale;
  final Map<String, dynamic> translations;

  AppLocalizations(this.locale, this.translations);

  static Future<AppLocalizations> load(Locale locale) async {
    const languages = ['en', 'id', 'hi', 'th', 'vi', 'ar'];

    final code = languages.contains(locale.languageCode)
        ? locale.languageCode
        : 'en';

    final data = await rootBundle.loadString(
      'lib/core/localization/translations/$code.json',
    );

    return AppLocalizations(Locale(code), json.decode(data));
  }

  String text(String key) => translations[key]?.toString() ?? key;

  bool get isRTL => locale.languageCode == 'ar';

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(
      context,
      AppLocalizations,
    )!;
  }
}

class AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['en', 'id', 'hi', 'th', 'vi', 'ar']
          .contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) =>
      AppLocalizations.load(locale);

  @override
  bool shouldReload(AppLocalizationsDelegate old) => false;
}
