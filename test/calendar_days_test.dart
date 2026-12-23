import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/worship/wird_models.dart';

void main() {
  group('حساب الأيام التقويمية حول التوقيت الصيفي', () {
    test('طرح يوم من منتصف الليل لا يقفز تاريخًا', () {
      // ٢٥ أبريل ٢٠٢٦ أول يوم كامل بعد بدء التوقيت الصيفي
      // في مصر؛ طرح ٢٤ ساعة كان يقع في ٢٣ أبريل ٢٣:٠٠.
      final result = addCalendarDays(DateTime(2026, 4, 25), -1);
      expect(dateKeyOf(result), '2026-04-24');
    });

    test('إضافة يوم في يوم انتهاء التوقيت الصيفي لا تكرر التاريخ', () {
      // ٢٩ أكتوبر ٢٠٢٦ يوم ٢٥ ساعة في مصر؛ إضافة ٢٤ ساعة
      // كانت تبقى في التاريخ نفسه.
      final result = addCalendarDays(DateTime(2026, 10, 29), 1);
      expect(dateKeyOf(result), '2026-10-30');
    });

    test('فرق الأيام التقويمية لا يتأثر بساعات اليوم', () {
      expect(
        calendarDaysBetween(DateTime(2026, 4, 23), DateTime(2026, 4, 25)),
        2,
      );
      expect(
        calendarDaysBetween(DateTime(2026, 10, 29), DateTime(2026, 10, 30)),
        1,
      );
    });

    test('سلسلة الورد لا تنكسر عند انتقال التوقيت الصيفي', () {
      final entries = [
        WirdDayEntry(
          dateKey: '2026-04-23',
          pages: 5,
          recordedAt: DateTime(2026, 4, 23, 21),
        ),
        WirdDayEntry(
          dateKey: '2026-04-24',
          pages: 5,
          recordedAt: DateTime(2026, 4, 24, 21),
        ),
        WirdDayEntry(
          dateKey: '2026-04-25',
          pages: 5,
          recordedAt: DateTime(2026, 4, 25, 21),
        ),
      ];
      expect(wirdStreak(entries, DateTime(2026, 4, 25, 22)), 3);
      final history = wirdHistory(entries, DateTime(2026, 4, 25), days: 3);
      expect(history.map((h) => dateKeyOf(h.date)).toList(), [
        '2026-04-23',
        '2026-04-24',
        '2026-04-25',
      ]);
    });
  });
}
