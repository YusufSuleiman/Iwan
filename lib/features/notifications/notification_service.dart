// خدمة إشعارات الصلاة المحلية (flutter_local_notifications).
//
// الأذونات والجدولة الدقيقة على أندرويد:
// - POST_NOTIFICATIONS (أندرويد ١٣+): يُطلب من واجهة الإعدادات صراحة،
//   لا عند أول تشغيل دون سياق.
// - الجدولة الدقيقة: نعلن SCHEDULE_EXACT_ALARM ونطلبها من المستخدم
//   من الإعدادات؛ إن لم تُمنح نجدول بوضع غير دقيق
//   (inexactAllowWhileIdle) فقد يتأخر الإشعار دقائق، بدل أن يفشل.
//   لا نستخدم USE_EXACT_ALARM لأنه مخصص لتطبيقات المنبه/التقويم
//   ويخضع لمراجعة المتجر، ولا منبّهات بملء الشاشة (قرار الخطة:
//   إشعارات عادية).
// - إعادة التشغيل: مستقبِل BOOT_COMPLETED في المانيفست يعيد جدولة
//   الإشعارات المخزّنة لدى الإضافة؛ وعند فتح التطبيق نعيد التخطيط
//   كاملًا من المواقيت والسجلات الحالية.
// - تغيّر المنطقة الزمنية/الساعة: مستقبِل TimeChangeReceiver يشغّل
//   إعادة تخطيط كاملة في الخلفية (timezone_reschedule.dart)، لأن
//   اللحظات المخزّنة محسوبة بالمنطقة القديمة.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../shared/app_log.dart';
import '../prayer_times/prayer_models.dart' show PrayerId;
import 'notification_actions.dart';
import 'qada_reminder_planner.dart';
import 'reminder_planner.dart';
import 'worship_reminder_planner.dart';

/// حالة أذونات الإشعارات كما تظهر في الإعدادات.
class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
  });

  /// null يعني غير معروف (منصة غير أندرويد أو فشل الاستعلام).
  final bool? notificationsEnabled;
  final bool? exactAlarmsAllowed;

  static const unknown = NotificationPermissionStatus(
    notificationsEnabled: null,
    exactAlarmsAllowed: null,
  );
}

class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<void>? _initializing;

  /// سلسلة تسلسل عمليات الجدولة/الإلغاء: استدعاءات متزامنة
  /// (تسجيل صلاة + تغيير إعداد + منتصف الليل) لا تتداخل
  /// إلغاءاتها وجدولاتها فتضيع تذكيرات أو تتكرر.
  Future<void> _queue = Future.value();

  Future<void> _serialized(Future<void> Function() operation) {
    final result = _queue.then((_) => operation());
    // فشل عملية لا يوقف ما بعدها.
    _queue = result.catchError((_) {});
    return result;
  }

  /// يُستدعى عند لمس إشعار (لا إجراء): فتح شاشة اليوم.
  void Function()? onNotificationTap;

  /// يُستدعى عند إجراء «صلّيت» والتطبيق في المقدمة.
  void Function(NotificationPrayerAction action)? onPrayerAction;

  /// يُستدعى عند لمس إشعار عبادات: فتح شاشة العبادات.
  void Function()? onWorshipTap;

  /// يُستدعى عند إجراء «قضيت واحدة» والتطبيق في المقدمة.
  void Function(NotificationQadaAction action)? onQadaAction;

  static const _channelId = 'prayer_reminders';
  static const _worshipChannelId = 'worship_reminders';
  static const _channelName = 'تذكيرات الصلاة';
  static const _channelDescription =
      'إشعار عند دخول وقت الصلاة وتذكيرات هادئة ما دامت لم تُسجَّل';

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  /// في اختبارات الويدجت لا توجد قنوات منصّة، فنتخطى الإضافة كلها.
  static bool get _inFlutterTest =>
      !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';

  Future<void> initialize() {
    if (_inFlutterTest) return Future.value();
    // مشاركة مستقبل واحد: من يستدعي أثناء التهيئة ينتظر اكتمالها
    // فعلًا، لا يجدول قبل جاهزية الإضافة فيفشل بصمت.
    return _initializing ??= _initialize();
  }

  /// يعيد قراءة منطقة الجهاز الزمنية الحالية.
  ///
  /// تُستدعى قبل كل جدولة لا عند التهيئة فقط: إن تغيّرت المنطقة
  /// والتطبيق حيّ (سفر/توقيت صيفي) تبقى tz.local القديمة وإلا
  /// جُدولت اللحظات بإزاحة خاطئة رغم إعادة التخطيط.
  Future<void> _refreshLocalTimezone() async {
    try {
      tz_data.initializeTimeZones();
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (e, stack) {
      // منطقة زمنية غير معروفة: نكمل بالافتراضية، والجدولة
      // بالساعة المحلية للجهاز تظل صحيحة عبر TZDateTime.from.
      logAppError('قراءة المنطقة الزمنية', e, stack);
    }
  }

  Future<void> _initialize() async {
    await _refreshLocalTimezone();
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_notification'),
        ),
        onDidReceiveNotificationResponse: _handleResponse,
        onDidReceiveBackgroundNotificationResponse:
            notificationBackgroundHandler,
      );
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      await _android?.createNotificationChannel(
        const AndroidNotificationChannel(
          _worshipChannelId,
          'تذكيرات العبادات',
          description: 'تذكير لطيف صباح يوم الصيام وفي يوم الصدقة',
          importance: Importance.defaultImportance,
        ),
      );
    } catch (_) {
      // الإشعارات غير متاحة (اختبارات/منصة أخرى): التطبيق يعمل بدونها.
    }
  }

  void _handleResponse(NotificationResponse response) {
    if (response.payload?.startsWith('worship|') ?? false) {
      onWorshipTap?.call();
      return;
    }
    final qadaAction = NotificationQadaAction.fromResponse(response);
    if (qadaAction != null) {
      onQadaAction?.call(qadaAction);
      return;
    }
    final action = NotificationPrayerAction.fromResponse(response);
    if (action != null) {
      onPrayerAction?.call(action);
    } else {
      onNotificationTap?.call();
    }
  }

  /// حمولة الإشعار الذي فتح التطبيق من الإغلاق، إن وجدت
  /// (لتوجيه إشعار العبادات إلى شاشته لا إلى اليوم).
  Future<String?> launchNotificationPayload() async {
    if (_inFlutterTest) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (!(details?.didNotificationLaunchApp ?? false)) return null;
      return details?.notificationResponse?.payload;
    } catch (_) {
      return null;
    }
  }

  Future<NotificationPermissionStatus> permissionStatus() async {
    if (_inFlutterTest) return NotificationPermissionStatus.unknown;
    try {
      return NotificationPermissionStatus(
        notificationsEnabled: await _android?.areNotificationsEnabled(),
        exactAlarmsAllowed: await _android?.canScheduleExactNotifications(),
      );
    } catch (_) {
      return NotificationPermissionStatus.unknown;
    }
  }

  /// طلب إذن الإشعارات (أندرويد ١٣+). يعيد الحالة بعد الطلب.
  Future<bool?> requestNotificationsPermission() async {
    try {
      return await _android?.requestNotificationsPermission();
    } catch (_) {
      return null;
    }
  }

  /// طلب إذن الجدولة الدقيقة؛ يفتح صفحة إعدادات النظام.
  Future<bool?> requestExactAlarmsPermission() async {
    try {
      return await _android?.requestExactAlarmsPermission();
    } catch (_) {
      return null;
    }
  }

  /// يستبدل كل الإشعارات المخططة الحالية بـ[planned].
  ///
  /// الإلغاء الكلي ثم الجدولة أبسط وأضمن من مطابقة الفروق، وعدد
  /// الإشعارات صغير (أسبوع × خمس صلوات × خانات قليلة).
  Future<void> scheduleAll(
    List<PlannedReminder> planned, {
    List<PlannedWorshipReminder> worshipReminders = const [],
    List<PlannedQadaReminder> qadaReminders = const [],
  }) => _serialized(
    () => _scheduleAll(
      planned,
      worshipReminders: worshipReminders,
      qadaReminders: qadaReminders,
    ),
  );

  Future<void> _scheduleAll(
    List<PlannedReminder> planned, {
    List<PlannedWorshipReminder> worshipReminders = const [],
    List<PlannedQadaReminder> qadaReminders = const [],
  }) async {
    if (_inFlutterTest) return;
    await initialize();
    await _refreshLocalTimezone();
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (e, stack) {
      logAppError('إلغاء الإشعارات المعلقة', e, stack);
      return;
    }
    if (planned.isEmpty && worshipReminders.isEmpty && qadaReminders.isEmpty) {
      return;
    }
    final exactAllowed =
        await _android?.canScheduleExactNotifications() ?? false;
    final mode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final reminder in planned) {
      // تفاصيل لكل إشعار: النص الموسع يحمل الحديث كاملًا
      // عند توسيع الإشعار، ولا يُقصّ.
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
          styleInformation: reminder.body.isEmpty
              ? null
              : BigTextStyleInformation(reminder.body),
          actions: const [
            AndroidNotificationAction(prayedActionId, 'صلّيت'),
            AndroidNotificationAction(prayedMosqueActionId, 'صلّيت في المسجد'),
          ],
        ),
      );
      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          payload: reminder.payload,
          scheduledDate: tz.TZDateTime.from(reminder.fireAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: mode,
        );
      } catch (e) {
        logAppError('جدولة تذكير ${reminder.id}', e);
      }
    }
    // تذكير القضاء: قناة الصلاة نفسها وإجراء «قضيت واحدة».
    for (final reminder in qadaReminders) {
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          category: AndroidNotificationCategory.reminder,
          styleInformation: BigTextStyleInformation(reminder.body),
          actions: const [
            AndroidNotificationAction(qadaPaidActionId, 'قضيت واحدة'),
          ],
        ),
      );
      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          payload: reminder.payload,
          scheduledDate: tz.TZDateTime.from(reminder.fireAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: mode,
        );
      } catch (e) {
        logAppError('جدولة تذكير قضاء ${reminder.id}', e);
      }
    }
    // تذكيرات العبادات: قناة أهدأ وبلا إجراءات.
    const worshipDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        _worshipChannelId,
        'تذكيرات العبادات',
        channelDescription: 'تذكير لطيف صباح يوم الصيام وفي يوم الصدقة',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        category: AndroidNotificationCategory.reminder,
      ),
    );
    for (final reminder in worshipReminders) {
      try {
        await _plugin.zonedSchedule(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          payload: reminder.payload,
          scheduledDate: tz.TZDateTime.from(reminder.fireAt, tz.local),
          notificationDetails: worshipDetails,
          androidScheduleMode: mode,
        );
      } catch (e) {
        logAppError('جدولة تذكير عبادات ${reminder.id}', e);
      }
    }
  }

  Future<void> cancelAll() => _serialized(() async {
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      // لا شيء لإلغائه.
    }
  });

  /// يلغي كل إشعارات صلاة بعينها، المجدولة والمعروضة حاليًا.
  ///
  /// إعادة الجدولة تلغي المجدول فقط؛ دون هذا يبقى إشعار «صلّيت»
  /// معروضًا بعد تسجيل الصلاة داخل التطبيق أو من إشعار آخر لها.
  Future<void> cancelPrayer(String dateKey, PrayerId prayer) =>
      _serialized(() async {
        if (_inFlutterTest) return;
        await initialize();
        for (var slot = 0; slot < maxReminderSlots; slot++) {
          try {
            await _plugin.cancel(id: reminderId(dateKey, prayer, slot));
          } catch (_) {
            // خانة غير موجودة: لا شيء.
          }
        }
      });

  /// يخفي الإشعارات المعروضة حاليًا لصلوات مسجّلة.
  ///
  /// إعادة الجدولة (scheduleAll) تلغي المعلّق فقط، فإشعار ظهر
  /// فعلًا ينجو منها: تسجيل الصلاة «غير مؤدّاة» صراحة، أو
  /// تطبيق إجراء منتظر عند فتح التطبيق، أو استيراد نسخة، كلها
  /// توقف التذكيرات القادمة وتبقي المعروض في درج الإشعارات
  /// يعرض «صلّيت» لصلاة حُسمت. لذلك بعد كل إعادة جدولة نفحص
  /// المعروض فعليًا ونلغي ما يخص صلاة مسجّلة، بمطابقة حمولته
  /// لا بتخمين خانات، فلا نمس إشعار صلاة لم تُسجَّل بعد.
  ///
  /// [recordedKeys] مفاتيح «yyyy-MM-dd/prayerName» لكل سجل قائم
  /// (مؤدّاة أو غير مؤدّاة صراحة؛ كلاهما يوقف التذكيرات).
  Future<void> dismissDisplayedForRecordedPrayers(Set<String> recordedKeys) =>
      _serialized(() async {
        if (_inFlutterTest || recordedKeys.isEmpty) return;
        await initialize();
        final List<ActiveNotification> active;
        try {
          active = await _plugin.getActiveNotifications();
        } catch (e, stack) {
          logAppError('فحص الإشعارات المعروضة', e, stack);
          return;
        }
        for (final id in displayedIdsForRecordedPrayers(active, recordedKeys)) {
          try {
            await _plugin.cancel(id: id);
          } catch (_) {
            // اختفى بين الفحص والإلغاء: لا شيء.
          }
        }
      });
}

/// معرّفات الإشعارات المعروضة التي تخص صلوات مسجّلة، من
/// حمولاتها «dateKey|prayerName|scheduledMs». حمولات القضاء
/// والعبادات تبدأ بوسم نصي فلا تطابق مفتاح صلاة أبدًا، وما لا
/// حمولة له أو بلا معرّف يُترك كما هو. دالة نقية للاختبار.
List<int> displayedIdsForRecordedPrayers(
  List<ActiveNotification> active,
  Set<String> recordedKeys,
) {
  final ids = <int>[];
  for (final notification in active) {
    final id = notification.id;
    final payload = notification.payload;
    if (id == null || payload == null) continue;
    final parts = payload.split('|');
    if (parts.length != 3) continue;
    // الجزء الثالث في حمولة الصلاة لحظة أذان رقمية؛ وسم
    // القضاء/العبادات النصي في الأول يمنع المطابقة أصلًا،
    // وهذا فحص ثانٍ حتى لا تُقرأ حمولة غريبة كصلاة.
    if (int.tryParse(parts[2]) == null) continue;
    if (recordedKeys.contains('${parts[0]}/${parts[1]}')) ids.add(id);
  }
  return ids;
}
