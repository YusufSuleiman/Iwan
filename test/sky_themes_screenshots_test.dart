// لقطات سماء القوس لكل صلاة والثيمات الخمسة فاتحًا وداكنًا
// ومنتقي الثيمات، إلى workspace/your_files/iwan-sky-themes-screens.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/home_shell.dart';
import 'package:iwan/app/theme.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/today/today_screen.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _outputDir = '/home/hatch/workspace/your_files/iwan-sky-themes-screens';
const _fontFamily = 'NotoSansArabic';

Future<void> _loadFonts() async {
  final arabic = FontLoader(_fontFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    arabic.addFont(
      File('/usr/share/fonts/truetype/noto/NotoSansArabic-$weight.ttf')
          .readAsBytes()
          .then(ByteData.sublistView),
    );
  }
  await arabic.load();
  final latin = FontLoader('NotoSansLatin');
  for (final name in ['NotoSans-Regular', 'NotoSans-Bold']) {
    final file = File('/usr/share/fonts/truetype/noto/$name.ttf');
    if (file.existsSync()) {
      latin.addFont(file.readAsBytes().then(ByteData.sublistView));
    }
  }
  await latin.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    File(
      '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes().then(ByteData.sublistView),
  );
  await icons.load();
}

ThemeData _withFont(ThemeData theme) => theme.copyWith(
  textTheme: theme.textTheme.apply(
    fontFamily: _fontFamily,
    fontFamilyFallback: const ['NotoSansLatin'],
  ),
  primaryTextTheme: theme.primaryTextTheme.apply(
    fontFamily: _fontFamily,
    fontFamilyFallback: const ['NotoSansLatin'],
  ),
);

Widget _harness({
  required GlobalKey boundaryKey,
  required IwanThemeId themeId,
  required ThemeMode mode,
  required Widget child,
}) {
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
    theme: _withFont(iwanLightTheme(themeId)),
    darkTheme: _withFont(iwanDarkTheme(themeId)),
    themeMode: mode,
    home: RepaintBoundary(key: boundaryKey, child: child),
  );
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  final boundary =
      boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory(_outputDir);
    await dir.create(recursive: true);
    await File('${dir.path}/$fileName')
        .writeAsBytes(byteData!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(_loadFonts);

  testWidgets('sky and themes screenshots', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final boundaryKey = GlobalKey();
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
      qadaRepository: InMemoryQadaRepository(),
      worshipRepository: InMemoryWorshipRepository(),
    );
    await state.refresh();
    final today = DateTime.now();

    // سماء كل صلاة عند منتصف نافذتها تقريبًا (مواقيت العيّنة).
    final skyTimes = <(String, int, int)>[
      ('fajr', 5, 58),
      ('dhuhr', 13, 16),
      ('asr', 15, 49),
      ('maghrib', 17, 39),
      ('isha', 21, 30),
    ];
    for (final (slug, hour, minute) in skyTimes) {
      await tester.pumpWidget(
        _harness(
          boundaryKey: boundaryKey,
          themeId: IwanThemeId.emerald,
          mode: ThemeMode.light,
          child: Scaffold(
            body: TodayScreen(
              state: state,
              nowOverride: DateTime(
                today.year,
                today.month,
                today.day,
                hour,
                minute,
              ),
            ),
          ),
        ),
      );
      await _capture(tester, boundaryKey, 'sky-$slug.png');
    }

    // قوس طويل على شاشة ضيقة ٣٢٠dp.
    tester.view.physicalSize = const Size(960, 2532);
    await tester.pumpWidget(
      _harness(
        boundaryKey: boundaryKey,
        themeId: IwanThemeId.emerald,
        mode: ThemeMode.light,
        child: Scaffold(
          body: TodayScreen(
            state: state,
            nowOverride: DateTime(today.year, today.month, today.day, 5, 58),
          ),
        ),
      ),
    );
    await _capture(tester, boundaryKey, 'tall-narrow320-fajr.png');
    tester.view.physicalSize = const Size(1170, 2532);

    // كل ثيم فاتحًا وداكنًا على شاشة اليوم.
    for (final id in IwanThemeId.values) {
      for (final (mode, suffix) in [
        (ThemeMode.light, 'light'),
        (ThemeMode.dark, 'dark'),
      ]) {
        await tester.pumpWidget(
          _harness(
            boundaryKey: boundaryKey,
            themeId: id,
            mode: mode,
            child: Scaffold(
              body: TodayScreen(
                state: state,
                nowOverride: DateTime(
                  today.year,
                  today.month,
                  today.day,
                  15,
                  49,
                ),
              ),
            ),
          ),
        );
        await _capture(tester, boundaryKey, 'theme-${id.name}-$suffix.png');
      }
    }

    // منتقي الثيمات في الإعدادات.
    await tester.pumpWidget(
      _harness(
        boundaryKey: boundaryKey,
        themeId: IwanThemeId.emerald,
        mode: ThemeMode.light,
        child: HomeShell(state: state),
      ),
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('الإعدادات'),
      ),
    );
    await _capture(tester, boundaryKey, 'settings-theme-picker-light.png');

    await tester.pumpWidget(
      _harness(
        boundaryKey: boundaryKey,
        themeId: IwanThemeId.emerald,
        mode: ThemeMode.dark,
        child: HomeShell(state: state),
      ),
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('الإعدادات'),
      ),
    );
    await _capture(tester, boundaryKey, 'settings-theme-picker-dark.png');
  });
}
