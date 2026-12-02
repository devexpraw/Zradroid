import 'package:flutter/material.dart';

class LanguageController extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  final List<Locale> supportedLocales = const [
    Locale('en'),
    Locale('id'),
    Locale('hi'),
    Locale('th'),
    Locale('vi'),
    Locale('ar'),
  ];

  void changeLanguage(String languageCode) {
    final selected = supportedLocales.firstWhere(
      (locale) => locale.languageCode == languageCode,
      orElse: () => const Locale('en'),
    );

    _locale = selected;
    notifyListeners();
  }
}
