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
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'notification_actions.dart';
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
  bool _initialized = false;

  /// يُستدعى عند لمس إشعار (لا إجراء): فتح شاشة اليوم.
  void Function()? onNotificationTap;

  /// يُستدعى عند إجراء «صلّيت» والتطبيق في المقدمة.
  void Function(NotificationPrayerAction action)? onPrayerAction;

  /// يُستدعى عند لمس إشعار عبادات: فتح شاشة العبادات.
  void Function()? onWorshipTap;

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

  Future<void> initialize() async {
    if (_initialized || _inFlutterTest) return;
    _initialized = true;
    try {
      tz_data.initializeTimeZones();
      final local = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(local.identifier));
    } catch (_) {
      // منطقة زمنية غير معروفة: نكمل بالافتراضية، والجدولة
      // بالساعة المحلية للجهاز تظل صحيحة عبر TZDateTime.from.
    }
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
    final action = NotificationPrayerAction.fromResponse(response);
    if (action != null) {
      onPrayerAction?.call(action);
    } else {
      onNotificationTap?.call();
    }
  }

  /// هل فُتح التطبيق بلمس إشعار؟ (لفتح شاشة اليوم عند الإقلاع)
  Future<bool> launchedFromNotification() async {
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      return details?.didNotificationLaunchApp ?? false;
    } catch (_) {
      return false;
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
  }) async {
    if (_inFlutterTest) return;
    await initialize();
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      return;
    }
    if (planned.isEmpty && worshipReminders.isEmpty) return;
    final exactAllowed =
        await _android?.canScheduleExactNotifications() ?? false;
    final mode = exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        actions: [
          AndroidNotificationAction(prayedActionId, 'صلّيت'),
          AndroidNotificationAction(prayedMosqueActionId, 'صلّيت في المسجد'),
        ],
      ),
    );
    for (final reminder in planned) {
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
        debugPrint('تعذّرت جدولة تذكير ${reminder.id}: $e');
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
        debugPrint('تعذّرت جدولة تذكير عبادات ${reminder.id}: $e');
      }
    }
  }

  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAllPendingNotifications();
    } catch (_) {
      // لا شيء لإلغائه.
    }
  }
}
