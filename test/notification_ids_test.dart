import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/notifications/notification_ids.dart';
import 'package:iwan/features/notifications/qada_reminder_planner.dart';
import 'package:iwan/features/notifications/reminder_planner.dart';
import 'package:iwan/features/notifications/worship_reminder_planner.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';

void main() {
  group('notification ids are collision-free by construction', () {
    test('prayer ids unique across days, prayers and slots', () {
      final ids = <int>{};
      for (var day = 0; day < 400; day++) {
        final date = DateTime.utc(2026).add(Duration(days: day));
        final key =
            '${date.year}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}';
        for (final prayer in PrayerId.values) {
          for (var slot = 0; slot < maxReminderSlots; slot++) {
            expect(ids.add(reminderId(key, prayer, slot)), isTrue);
          }
        }
      }
    });

    test('ranges for prayer, qada and worship never overlap', () {
      final prayerIds = {
        for (final prayer in PrayerId.values)
          reminderId('2026-12-22', prayer, 0),
        reminderId('2036-12-22', PrayerId.isha, maxReminderSlots - 1),
      };
      final qadaIds = {
        qadaReminderId('2026-12-22'),
        qadaReminderId('2036-12-22'),
      };
      final worshipIds = {
        for (final kind in WorshipReminderKind.values)
          worshipReminderId(
            kind,
            kind == WorshipReminderKind.charityMonth ? '2026-12' : '2026-12-22',
          ),
      };
      expect(prayerIds.intersection(qadaIds), isEmpty);
      expect(prayerIds.intersection(worshipIds), isEmpty);
      expect(qadaIds.intersection(worshipIds), isEmpty);
      for (final id in [...prayerIds, ...qadaIds, ...worshipIds]) {
        expect(id, inInclusiveRange(1, 0x7fffffff));
      }
    });

    test('ids are stable for the same input', () {
      expect(
        reminderId('2026-12-22', PrayerId.fajr, 1),
        reminderId('2026-12-22', PrayerId.fajr, 1),
      );
      expect(qadaReminderId('2026-12-22'), qadaReminderId('2026-12-22'));
    });
  });

  group('time-change rescheduling is wired on Android', () {
    test('manifest declares the receiver for time broadcasts', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('.TimeChangeReceiver'));
      expect(manifest, contains('android.intent.action.TIMEZONE_CHANGED'));
      expect(manifest, contains('android.intent.action.TIME_SET'));
      expect(manifest, contains('android.intent.action.DATE_CHANGED'));
    });

    test('dart entrypoint exists for the receiver', () {
      final main = File('lib/main.dart').readAsStringSync();
      expect(main, contains('timeChangeRescheduleEntrypoint'));
      expect(main, contains("@pragma('vm:entry-point')"));
    });
  });
}
