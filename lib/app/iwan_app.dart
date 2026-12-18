import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;

import 'home_shell.dart';
import 'theme.dart';

class IwanApp extends StatelessWidget {
  const IwanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'إيوان',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: iwanLightTheme(),
      darkTheme: iwanDarkTheme(),
      themeMode: ThemeMode.system,
      home: const HomeShell(),
    );
  }
}
