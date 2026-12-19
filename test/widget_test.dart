import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scrollable;
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/iwan_app.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/records/records_repository.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

void main() {
  SharedPreferences.setMockInitialValues({});
  testWidgets('Iwan app shell shows today screen and navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = AppState(
      repository: PrayerRepository(apiSource: FakePrayerSource()),
      recordsRepository: InMemoryRecordsRepository(),
    );
    await state.refresh();
    await tester.pumpWidget(IwanApp(state: state));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('إيوان'), findsWidgets);
    expect(find.text('اليوم'), findsWidgets);
    expect(find.text('القضاء'), findsWidgets);
    // القوس يعرض الصلاة الحالية أو التالية حسب وقت التشغيل.
    expect(
      find.textContaining('وقت صلاة').evaluate().isNotEmpty ||
          find.text('الصلاة التالية').evaluate().isNotEmpty,
      isTrue,
    );
    // زر «صلّيت» يظهر للصلاة الحالية فقط، فلا يوجد قبل أول صلاة.
    await tester.scrollUntilVisible(
      find.text('صلوات اليوم'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('صلوات اليوم'), findsOneWidget);
    // مواقيت حقيقية بأرقام عربية مشرقية. قد يتكرر وقت الصلاة
    // الحالية بين القوس والقائمة حسب وقت تشغيل الاختبار.
    expect(find.text('٠٥:١٢'), findsWidgets);
    expect(find.text('١٨:٢١'), findsWidgets);
  });
}
