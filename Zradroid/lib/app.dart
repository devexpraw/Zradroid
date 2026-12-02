import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme/app_theme.dart';
import 'core/localization/app_localizations.dart';
import 'core/localization/language_controller.dart';

class ZradroidApp extends StatefulWidget {
  const ZradroidApp({super.key});

  @override
  State<ZradroidApp> createState() => _ZradroidAppState();
}

class _ZradroidAppState extends State<ZradroidApp> {
  final LanguageController languageController =
      LanguageController();

  @override
  void dispose() {
    languageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: languageController,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Zradroid',
          theme: AppTheme.dark,
          locale: languageController.locale,
          supportedLocales: const [
            Locale('en'),
            Locale('id'),
            Locale('hi'),
            Locale('th'),
            Locale('vi'),
            Locale('ar'),
          ],
          localizationsDelegates: const [
            AppLocalizationsDelegate(),
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) {
              final lang = AppLocalizations.of(context);

              return Scaffold(
                appBar: AppBar(
                  title: Text(lang.text('app_name')),
                ),
                body: Center(
                  child: Text(lang.text('dashboard')),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
