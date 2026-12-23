import '../features/notifications/hadith_selector.dart';
import '../features/notifications/notification_service.dart';
import '../features/notifications/qada_reminder_planner.dart';
import '../features/notifications/reminder_planner.dart';
import '../features/notifications/worship_reminder_planner.dart';
import '../features/prayer_times/prayer_models.dart';
import '../features/qada/qada_models.dart';
import '../features/records/prayer_record.dart';
import '../features/widget/home_widget_data.dart';
import '../features/worship/wird_models.dart';
import '../features/worship/worship_models.dart';
import 'preferences_store.dart';
import 'reschedule_lock.dart';

/// لقطة البيانات التي تحتاجها إعادة جدولة كل التذكيرات.
///
/// تمرير لقطة صريحة بدل [AppState] يبقي اتجاه الاعتماد واحدًا:
/// الحالة تجمع البيانات، والمنسّق يخطط ويسلّم للخدمات.
typedef ReminderSnapshot = ({
  List<DayPrayerTimes> days,
  List<PrayerRecord> records,
  AppSettings settings,
  HadithRotationState hadithRotation,
  QadaBalances qadaBalances,
  List<QadaMovement> qadaMovements,
  List<WorshipCheckIn> worshipCheckIns,
  List<WirdDayEntry> wirdEntries,
});

/// ينسّق مخططات التذكيرات النقية مع خدمة الإشعارات والودجت.
///
/// لا يملك المنسّق حالة مستخدم ولا يقرأ المستودعات؛ وظيفته تحويل
/// لقطة حالية إلى خطط، وحفظ دوران الأحاديث بعد التخطيط، ثم
/// جدولة النتائج وتحديث ودجت الشاشة الرئيسية بنفس البيانات.
class ReminderCoordinator {
  ReminderCoordinator({
    required this.notifications,
    required this.preferences,
    RescheduleLock? lock,
  }) : _lock = lock ?? RescheduleLock();

  final NotificationService notifications;
  final PreferencesStore preferences;
  final RescheduleLock _lock;

  /// سلسلة تسلسل إعادة الجدولة داخل هذه الـisolate.
  ///
  /// دونها قد تتداخل لقطتان متزامنتان (تسجيل صلاة + تغيير إعداد
  /// مثلًا): تبدأ القديمة، ثم الجديدة، ثم تصل القديمة أخيرًا إلى
  /// الجدولة أو الودجت أو حفظ دوران الأحاديث فتطغى على الأحدث.
  /// بالسلسلة تُنفَّذ اللقطات بترتيب استدعائها كاملة، فالأخيرة
  /// المستدعاة هي الأخيرة المطبَّقة دائمًا.
  ///
  /// وبين الـisolates والعمليات يسلّسل [RescheduleLock] التنفيذ
  /// نفسه (واجهة التطبيق مقابل محرك خلفية تغيّر المنطقة الزمنية
  /// مثلًا). حدّ معروف: معالج إجراءات الإشعارات في الخلفية لا
  /// يعيد الجدولة أصلًا، بل يلغي خانات صلاة بعينها، فلا يدخل
  /// القفل؛ إلغاؤه قد يتقاطع نظريًا مع جدولة جارية، وأثره
  /// الأقصى إشعار يُعاد جدولته ثم يختفي عند أول إعادة جدولة
  /// تالية أو يبقى معروضًا حتى تسجيل صلاته.
  Future<void> _queue = Future.value();

  Future<void> reschedule(ReminderSnapshot snapshot) {
    final result = _queue.then((_) => _lock.run(() => _reschedule(snapshot)));
    // فشل لقطة لا يوقف ما بعدها، وخطؤها يصل مستدعيها وحده.
    _queue = result.catchError((_) {});
    return result;
  }

  Future<void> _reschedule(ReminderSnapshot snapshot) async {
    final settings = snapshot.settings;
    final now = DateTime.now();
    final planned = planReminders(
      days: snapshot.days,
      records: snapshot.records,
      pattern: settings.reminderPattern,
      enabled: settings.remindersEnabled,
      now: now,
      hadithEnabled: settings.hadithEnabled,
      hadithSelector: HadithSelector(
        snapshot.hadithRotation,
        mosqueJamaahHadithEnabled: settings.mosqueJamaahHadithEnabled,
      ),
    );
    await preferences.saveHadithRotation(snapshot.hadithRotation);
    final qadaPlanned = planQadaReminders(
      enabled: settings.qadaReminderEnabled,
      hour: settings.qadaReminderHour,
      balances: snapshot.qadaBalances,
      movements: snapshot.qadaMovements,
      now: now,
      numerals: settings.numerals,
    );
    final worshipPlanned = planWorshipReminders(
      settings: settings,
      checkIns: snapshot.worshipCheckIns,
      now: now,
      wirdEntries: snapshot.wirdEntries,
    );
    await notifications.scheduleAll(
      planned,
      worshipReminders: worshipPlanned,
      qadaReminders: qadaPlanned,
    );
    // المعروض حاليًا لا يمسّه إلغاء المعلّق: إشعار صلاة سُجّلت
    // (مؤدّاة أو غير مؤدّاة) يجب أن يختفي من الدرج أيضًا، أيًا
    // كان مسار التسجيل الذي أطلق إعادة الجدولة هذه.
    await notifications.dismissDisplayedForRecordedPrayers({
      for (final record in snapshot.records)
        '${record.dateKey}/${record.prayer.name}',
    });
    // ودجت الشاشة الرئيسية تتبع نفس لحظات التغيير: تسجيل صلاة،
    // تغيير موقع/مصدر/أرقام، ومنتصف الليل.
    await updateHomeWidgetData(
      days: snapshot.days,
      records: snapshot.records,
      numerals: settings.numerals,
      themeId: settings.themeId,
    );
  }
}
