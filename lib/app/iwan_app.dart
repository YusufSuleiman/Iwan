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

class _IwanAppState extends State<IwanApp> with WidgetsBindingObserver {
  late final AppState _state = widget.state ?? AppState();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.state == null) _state.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // العودة من الخلفية: التقاط تسجيلات الإشعارات وتغيّر اليوم.
    if (state == AppLifecycleState.resumed) _state.onResumed();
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
