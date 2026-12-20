// لقطات منتقي الخطوط: شاشة اليوم بالمراعي وبعارف رقعة،
// ومنتقي الخطوط في الإعدادات فاتحًا وداكنًا، بالخطوط المضمّنة
// نفسها من assets/fonts.
//
// التشغيل: flutter test test/fonts_screenshots_test.dart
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
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

const _outputDir = '/home/hatch/workspace/your_files/iwan-fonts-screens';

/// تحميل كل الخطوط المضمّنة بأسماء عائلاتها في pubspec
/// (بادئة اسم الملف قبل الشرطة).
Future<void> _loadFonts() async {
  final dir = Directory('assets/fonts');
  final byFamily = <String, List<File>>{};
  for (final entity in dir.listSync()) {
    if (entity is! File || !entity.path.endsWith('.ttf')) continue;
    final name = entity.uri.pathSegments.last;
    final family = name.substring(0, name.indexOf('-'));
    byFamily.putIfAbsent(family, () => []).add(entity);
  }
  for (final entry in byFamily.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(
        file.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await loader.load();
  }

  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    File(
      '/home/hatch/workspace/tools/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
  );
  await icons.load();
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundaryKey,
  String fileName,
) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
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

Future<void> _pumpApp(
  WidgetTester tester,
  GlobalKey boundaryKey, {
  required IwanFontId font,
  required ThemeMode mode,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final state = AppState(
    repository: PrayerRepository(apiSource: FakePrayerSource()),
    recordsRepository: InMemoryRecordsRepository(),
    qadaRepository: InMemoryQadaRepository(),
    worshipRepository: InMemoryWorshipRepository(),
    initialSettings: AppSettings(fontId: font),
  );
  await state.refresh();
  await tester.pumpWidget(
    MaterialApp(
      title: 'إيوان',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: iwanLightTheme(IwanThemeId.emerald, font),
      darkTheme: iwanDarkTheme(IwanThemeId.emerald, font),
      themeMode: mode,
      home: RepaintBoundary(
        key: boundaryKey,
        child: HomeShell(state: state),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  SharedPreferences.setMockInitialValues({});
  setUpAll(_loadFonts);

  testWidgets('today in Almarai', (tester) async {
    final key = GlobalKey();
    await _pumpApp(
      tester,
      key,
      font: IwanFontId.almarai,
      mode: ThemeMode.light,
    );
    await _capture(tester, key, 'today-almarai-light.png');
  });

  testWidgets('today in Aref Ruqaa', (tester) async {
    final key = GlobalKey();
    await _pumpApp(
      tester,
      key,
      font: IwanFontId.arefRuqaa,
      mode: ThemeMode.light,
    );
    await _capture(tester, key, 'today-aref-ruqaa-light.png');
  });

  for (final (mode, suffix) in [
    (ThemeMode.light, 'light'),
    (ThemeMode.dark, 'dark'),
  ]) {
    testWidgets('font picker $suffix', (tester) async {
      final key = GlobalKey();
      await _pumpApp(tester, key, font: IwanFontId.almarai, mode: mode);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('الإعدادات'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.scrollUntilVisible(
        find.text('خط التطبيق'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      await _capture(tester, key, 'settings-font-picker-$suffix.png');
    });
  }
}
