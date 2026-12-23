// إجراءات إشعارات الصلاة: «صلّيت» و«صلّيت في المسجد».
//
// الإجراء دون واجهة يعمل في isolate خلفية منفصلة (حتى والتطبيق
// مغلق): نسجّل الصلاة مباشرة في قاعدة drift ونلغي بقية تذكيراتها.
// إن فشل أي شيء في الخلفية يُحفظ الإجراء في قائمة انتظار
// (SharedPreferences) ويطبّقه التطبيق عند أول تشغيل، فلا يضيع تسجيل.
import '../../shared/app_log.dart';

import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';
import '../qada/qada_models.dart';
import '../qada/qada_repository.dart';
import '../records/records_repository.dart';
import '../widget/home_widget_data.dart';
import 'qada_reminder_planner.dart'
    show qadaReminderId, qadaReminderDateKeysToCancel;
import 'reminder_planner.dart';

const prayedActionId = 'prayed';
const prayedMosqueActionId = 'prayed_mosque';
const qadaPaidActionId = 'qada_paid';

const _pendingActionsKey = 'pending_notification_actions_v1';

/// إجراء مُفكَّك من حمولة إشعار.
class NotificationPrayerAction {
  const NotificationPrayerAction({
    required this.dateKey,
    required this.prayer,
    required this.scheduledAt,
    required this.mosque,
    required this.at,
  });

  final String dateKey;
  final PrayerId prayer;
  final DateTime scheduledAt;
  final bool mosque;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'prayer': prayer.name,
    'scheduledAtMs': scheduledAt.millisecondsSinceEpoch,
    'mosque': mosque,
    'atMs': at.millisecondsSinceEpoch,
  };

  static NotificationPrayerAction? fromJson(Map<String, dynamic> json) {
    final prayer = PrayerId.values
        .where((p) => p.name == json['prayer'])
        .firstOrNull;
    if (prayer == null || json['dateKey'] is! String) return null;
    return NotificationPrayerAction(
      dateKey: json['dateKey'] as String,
      prayer: prayer,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(
        (json['scheduledAtMs'] as num).toInt(),
      ),
      mosque: json['mosque'] as bool? ?? false,
      at: DateTime.fromMillisecondsSinceEpoch((json['atMs'] as num).toInt()),
    );
  }

  /// يفكّ استجابة إشعار؛ يعيد null إن لم تكن إجراء تسجيل صلاة.
  static NotificationPrayerAction? fromResponse(
    NotificationResponse response, {
    DateTime? at,
  }) {
    final actionId = response.actionId;
    if (actionId != prayedActionId && actionId != prayedMosqueActionId) {
      return null;
    }
    final parts = (response.payload ?? '').split('|');
    if (parts.length != 3) return null;
    final prayer = PrayerId.values.where((p) => p.name == parts[1]).firstOrNull;
    final scheduledMs = int.tryParse(parts[2]);
    if (prayer == null || scheduledMs == null) return null;
    return NotificationPrayerAction(
      dateKey: parts[0],
      prayer: prayer,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(scheduledMs),
      mosque: actionId == prayedMosqueActionId,
      at: at ?? DateTime.now(),
    );
  }
}

/// يطبّق إجراء تسجيل على مستودع السجلات (يحافظ على علامة مسجد سابقة).
///
/// مكرَّر التطبيق بأمان: لمس «صلّيت» مرتين أو لمس إشعار قديم بعد
/// التسجيل داخل التطبيق لا يحرّك وقت الأداء الأصلي؛ علامة المسجد
/// وحدها قد تُضاف.
Future<void> applyPrayerAction(
  RecordsRepository repository,
  NotificationPrayerAction action,
) async {
  final existing = await repository.recordsBetween(
    action.dateKey,
    action.dateKey,
  );
  final previous = existing.where((r) => r.prayer == action.prayer).firstOrNull;
  if (previous != null && previous.prayed) {
    if (action.mosque && !previous.mosque) {
      await repository.upsert(previous.copyWith(mosque: true));
    }
    return;
  }
  await repository.upsert(
    PrayerRecord(
      dateKey: action.dateKey,
      prayer: action.prayer,
      prayed: true,
      scheduledAt: action.scheduledAt,
      prayedAt: action.at,
      mosque: action.mosque || (previous?.mosque ?? false),
    ),
  );
}

/// يحفظ إجراءً ليتطبّق عند تشغيل التطبيق (مسار احتياطي).
Future<void> queuePrayerAction(NotificationPrayerAction action) async {
  final prefs = await SharedPreferences.getInstance();
  // القائمة قد كتبها isolate آخر بعد تحميل هذه النسخة؛ دون
  // إعادة التحميل قد نمسح إجراءاته المنتظرة عند الحفظ.
  await prefs.reload();
  final pending = prefs.getStringList(_pendingActionsKey) ?? [];
  pending.add(jsonEncode(action.toJson()));
  if (!await prefs.setStringList(_pendingActionsKey, pending)) {
    logAppError(
      'حفظ إجراء إشعار منتظر',
      StateError('رفضت المنصة الكتابة (false)'),
    );
  }
}

/// يطبّق الإجراءات المنتظرة؛ يعيد عدد ما طُبّق.
///
/// ما طُبّق يُمسح، وما فشل تطبيقه (قاعدة مقفلة مثلًا) يبقى في
/// القائمة للمحاولة التالية بدل ضياع تسجيل الصلاة. الإجراء
/// التالف الذي لا يُفكّ أصلًا يُسقَط حتى لا يعلّق القائمة.
Future<int> drainPendingPrayerActions(RecordsRepository repository) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    // الإجراء قد كُتب من isolate الخلفية بعد تحميل هذه النسخة
    // للإعدادات؛ دون إعادة التحميل تظل القائمة غير مرئية حتى
    // إعادة تشغيل التطبيق.
    await prefs.reload();
    final pending = prefs.getStringList(_pendingActionsKey) ?? const [];
    if (pending.isEmpty) return 0;
    var applied = 0;
    final remaining = <String>[];
    for (final raw in pending) {
      final NotificationPrayerAction? action;
      try {
        action = NotificationPrayerAction.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
      } catch (e, stack) {
        logAppError('فكّ إجراء إشعار منتظر تالف', e, stack);
        continue;
      }
      if (action == null) continue;
      try {
        await applyPrayerAction(repository, action);
        applied++;
      } catch (e, stack) {
        logAppError('تطبيق إجراء إشعار منتظر', e, stack);
        // فشل مؤقت لا يمسح الإجراء؛ يبقى للمحاولة التالية.
        remaining.add(raw);
      }
    }
    final saved = remaining.isEmpty
        ? await prefs.remove(_pendingActionsKey)
        : await prefs.setStringList(_pendingActionsKey, remaining);
    if (!saved) {
      logAppError(
        'تحديث قائمة إجراءات الإشعارات المنتظرة',
        StateError('رفضت المنصة الكتابة (false)'),
      );
    }
    return applied;
  } catch (e, stack) {
    logAppError('قراءة إجراءات الإشعارات المنتظرة', e, stack);
    return 0;
  }
}

/// لقطة قائمة الإجراءات المنتظرة قبل استيراد نسخة احتياطية،
/// أو null إن غابت. إعادة التحميل أولًا لأن isolate الخلفية
/// قد تكون كتبتها بعد تحميل هذه النسخة.
Future<List<String>?> snapshotPendingPrayerActions() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  final pending = prefs.getStringList(_pendingActionsKey);
  return pending == null ? null : List.of(pending);
}

/// مسح قائمة الإجراءات المنتظرة مع فحص النتيجة: إجراءات
/// البيانات القديمة لا يجوز أن تُبعث فوق بيانات مستوردة.
/// يعيد false إن لم يثبت المسح بقراءة تحقق.
Future<bool> clearPendingPrayerActions() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.remove(_pendingActionsKey)) {
      logAppError(
        'مسح إجراءات الإشعارات المنتظرة',
        StateError('رفضت المنصة الكتابة (false)'),
      );
      return false;
    }
    return prefs.getStringList(_pendingActionsKey) == null;
  } catch (e, stack) {
    logAppError('مسح إجراءات الإشعارات المنتظرة', e, stack);
    return false;
  }
}

/// استرجاع لقطة [snapshotPendingPrayerActions] حرفيًا عند
/// تعويض استيراد فاشل، مع فحص النتيجة بقراءة تحقق.
Future<bool> restorePendingPrayerActions(List<String>? snapshot) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final written = snapshot == null
        ? await prefs.remove(_pendingActionsKey)
        : await prefs.setStringList(_pendingActionsKey, snapshot);
    if (!written) {
      logAppError(
        'استرجاع إجراءات الإشعارات المنتظرة',
        StateError('رفضت المنصة الكتابة (false)'),
      );
      return false;
    }
    final current = prefs.getStringList(_pendingActionsKey);
    if (snapshot == null) return current == null;
    if (current == null || current.length != snapshot.length) return false;
    for (var i = 0; i < snapshot.length; i++) {
      if (current[i] != snapshot[i]) return false;
    }
    return true;
  } catch (e, stack) {
    logAppError('استرجاع إجراءات الإشعارات المنتظرة', e, stack);
    return false;
  }
}

/// معالج إجراءات الإشعارات في الخلفية (نقطة دخول isolate منفصلة).
///
/// ملحوظة أمانة: هذا المسار لا يمكن التحقق منه هنا دون جهاز أندرويد؛
/// لذلك كل خطوة محمية، وأي فشل يحوّل الإجراء إلى قائمة الانتظار
/// التي يطبّقها التطبيق عند التشغيل.
@pragma('vm:entry-point')
void notificationBackgroundHandler(NotificationResponse response) async {
  final qadaAction = NotificationQadaAction.fromResponse(response);
  if (qadaAction != null) {
    try {
      DartPluginRegistrant.ensureInitialized();
    } catch (_) {}
    var remainingAfter = -1;
    try {
      final repository = DriftQadaRepository();
      await repository.deduct(qadaAction.prayer);
      remainingAfter = QadaBalances.fromMovements(await repository.movements())
          .totalRemaining;
    } catch (_) {
      // الرصيد صفر أو فشل: إعادة الجدولة عند التشغيل تحسم.
    }
    try {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.cancel(id: qadaReminderId(qadaAction.dateKey));
      // خصم أوصل المتبقي صفرًا: تذكيرات قضاء مستقبلية
      // مجدولة من قبل لا معنى لها، تُلغى الآن من الخلفية
      // بدل انتظار فتح التطبيق.
      if (remainingAfter == 0) {
        for (final dateKey in qadaReminderDateKeysToCancel(DateTime.now())) {
          await plugin.cancel(id: qadaReminderId(dateKey));
        }
      }
    } catch (_) {}
    return;
  }
  final action = NotificationPrayerAction.fromResponse(response);
  if (action == null) return;
  try {
    DartPluginRegistrant.ensureInitialized();
  } catch (_) {
    // بعض البيئات تسجّل الإضافات تلقائيًا.
  }
  try {
    await applyPrayerAction(DriftRecordsRepository(), action);
  } catch (_) {
    try {
      await queuePrayerAction(action);
    } catch (_) {
      // لا شيء آخر يمكن فعله من الخلفية.
    }
  }
  // تعليم الصلاة مسجلة في بيانات ودجت الشاشة الرئيسية.
  await markPrayedInHomeWidgetData(action.dateKey, action.prayer);
  // إلغاء بقية تذكيرات هذه الصلاة حتى لا تصل بعد تسجيلها.
  try {
    final plugin = FlutterLocalNotificationsPlugin();
    for (var slot = 0; slot < maxReminderSlots; slot++) {
      await plugin.cancel(id: reminderId(action.dateKey, action.prayer, slot));
    }
  } catch (_) {
    // إعادة الجدولة عند تشغيل التطبيق ستلغيها على أي حال.
  }
}

/// إجراء «قضيت واحدة» من إشعار القضاء.
class NotificationQadaAction {
  const NotificationQadaAction({required this.dateKey, required this.prayer});

  final String dateKey;
  final PrayerId prayer;

  static NotificationQadaAction? fromResponse(NotificationResponse response) {
    if (response.actionId != qadaPaidActionId) return null;
    final parts = (response.payload ?? '').split('|');
    if (parts.length != 3 || parts[0] != 'qada') return null;
    final prayer = PrayerId.values.where((p) => p.name == parts[2]).firstOrNull;
    if (prayer == null) return null;
    return NotificationQadaAction(dateKey: parts[1], prayer: prayer);
  }
}
