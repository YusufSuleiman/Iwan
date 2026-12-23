// اختيار الإشعارات المعروضة الواجب إخفاؤها بعد تسجيل صلاتها:
// مطابقة الحمولة مع السجلات القائمة، دون مساس بغيرها.
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/notifications/notification_service.dart';

void main() {
  const recorded = {'2026-12-23/fajr', '2026-12-22/isha'};

  ActiveNotification active(int? id, String? payload) =>
      ActiveNotification(id: id, payload: payload);

  test('يختار معروض الصلاة المسجلة فقط بكل خاناتها', () {
    final ids = displayedIdsForRecordedPrayers([
      // أذان الفجر وتذكير حديثه: كلاهما لصلاة مسجلة.
      active(101, '2026-12-23|fajr|1766460000000'),
      active(102, '2026-12-23|fajr|1766460300000'),
      // عشاء أمس مسجلة أيضًا.
      active(103, '2026-12-22|isha|1766410000000'),
      // ظهر اليوم لم تُسجَّل بعد: يبقى معروضًا.
      active(104, '2026-12-23|dhuhr|1766480000000'),
      // فجر غد لم يُسجَّل: يبقى.
      active(105, '2026-12-24|fajr|1766540000000'),
    ], recorded);
    expect(ids, [101, 102, 103]);
  });

  test('لا يمس إشعارات القضاء والعبادات ولا الحمولات التالفة', () {
    final ids = displayedIdsForRecordedPrayers([
      active(201, 'qada|2026-12-23|fajr'),
      active(202, 'worship|400000123'),
      active(203, null),
      active(null, '2026-12-23|fajr|1766460000000'),
      active(204, 'حمولة تالفة'),
      active(205, '2026-12-23|fajr|ليست لحظة'),
    ], recorded);
    expect(ids, isEmpty);
  });

  test('بلا سجلات لا شيء يُخفى', () {
    expect(
      displayedIdsForRecordedPrayers([
        active(101, '2026-12-23|fajr|1766460000000'),
      ], const {}),
      isEmpty,
    );
  });
}
