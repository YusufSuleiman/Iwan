import 'package:material_ui/material_ui.dart';

import 'app/iwan_app.dart';
import 'app/timezone_reschedule.dart';

void main() {
  runApp(const IwanApp());
}

/// نقطة دخول خلفية يناديها مستقبِل أندرويد عند تغيّر المنطقة
/// الزمنية أو ضبط الساعة، ليعيد جدولة التذكيرات دون فتح التطبيق.
@pragma('vm:entry-point')
void timeChangeRescheduleEntrypoint() {
  runTimeChangeReschedule();
}
