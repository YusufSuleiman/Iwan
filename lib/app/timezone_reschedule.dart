// إعادة جدولة التذكيرات في الخلفية عند تغيّر المنطقة الزمنية
// أو ضبط ساعة الجهاز (سفر، توقيت صيفي، ضبط يدوي).
//
// مستقبِل أندرويد (TimeChangeReceiver) يشغّل محرك Flutter في
// الخلفية وينادي نقطة الدخول في main.dart، فتُعاد قراءة
// الإعدادات والمواقيت والسجلات بالمنطقة الزمنية الجديدة وتُجدول
// التذكيرات من الصفر، دون أن يفتح المستخدم التطبيق. دون هذا
// تبقى الإشعارات على لحظات المنطقة القديمة حتى أول فتح.
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../shared/app_log.dart';
import 'app_state.dart';

const _doneChannel = MethodChannel('com.yusufsuleiman.iwan/time_change');

Future<void> runTimeChangeReschedule() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {
    // بعض البيئات تسجّل الإضافات تلقائيًا.
  }
  final state = AppState();
  try {
    // مهلة صريحة: مستقبِل البث لا ينتظر بلا حد، والجدولة
    // القديمة تبقى إن تعذّر الإكمال (refresh لا يلغيها عند
    // فشل جلب المواقيت).
    await state.load().timeout(const Duration(seconds: 25));
  } catch (e, stack) {
    logAppError('إعادة جدولة تغيّر الوقت', e, stack);
  } finally {
    state.dispose();
    try {
      await _doneChannel.invokeMethod<void>('done');
    } catch (_) {
      // لا مستقبِل يستمع (تشغيل يدوي): لا شيء.
    }
  }
}
