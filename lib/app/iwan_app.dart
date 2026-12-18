import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;

import 'app_state.dart';
import 'home_shell.dart';
import 'theme.dart';

class IwanApp extends StatefulWidget {
  const IwanApp({super.key, this.state});

  /// تُحقن في الاختبارات؛ في التشغيل الحقيقي تُنشأ وتُحمَّل هنا.
  final AppState? state;

  @override
  State<IwanApp> createState() => _IwanAppState();
}

class _IwanAppState extends State<IwanApp> {
  late final AppState _state = widget.state ?? AppState();

  @override
  void initState() {
    super.initState();
    if (widget.state == null) _state.load();
  }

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
      home: HomeShell(state: _state),
    );
  }
}
