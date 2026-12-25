import '../shared/app_log.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../features/notifications/hadith_selector.dart';
import '../features/prayer_times/prayer_models.dart';

/// القيم المقروءة من تخزين التفضيلات عند بدء التشغيل.
typedef StoredPreferences = ({
  AppSettings? settings,
  bool hadSavedSettings,
  bool? onboardingCompleted,
  HadithRotationState? hadithRotation,

  /// حدّ تفعيل الإضافة التلقائية للقضاء؛ null قبل أول تفعيل.
  DateTime? autoQadaSince,

  /// آخر لحظة وصلت إليها مزامنة القضاء التلقائي بنجاح.
  /// عند فشل جلب شهر تقف عند بداية ذلك الشهر، فلا تتجاوزه
  /// وتضيع فوائته. null في النسخ قبل تتبّع المزامنة.
  DateTime? autoQadaLastSyncAt,

  /// عدد فوائت فترة غياب أُضيفت ولم يرَ المستخدم رسالتها
  /// بعد؛ يُحفظ حتى لا تضيع الرسالة بإغلاق التطبيق قبلها.
  int autoQadaCatchUpNoticeCount,

  /// عدد فوائت أُضيفت في مزامنة لم تكتمل لفشل جلب شهر،
  /// تنتظر اكتمال المزامنة لتظهر في رسالة واحدة بالعدد
  /// الكلي لا رسائل جزئية. وبداية فترة غيابها لحساب العتبة.
  int autoQadaCatchUpDeferredCount,
  DateTime? autoQadaCatchUpDeferredSince,
});

/// لقطة خام لقيم التفضيلات التي يمسّها استيراد نسخة
/// احتياطية، لاسترجاعها حرفيًا عند تعويض استيراد فاشل.
/// null يعني غياب المفتاح أصلًا، فيُحذف عند الاسترجاع
/// بدل كتابة قيمة مخترعة.
typedef PreferencesSnapshot = ({
  String? settingsJson,
  bool? onboardingCompleted,
});

/// حدود التخزين الخفيف للتطبيق.
///
/// يملك هذا المكوّن مفاتيح [SharedPreferences] وصيغ JSON الخاصة
/// بالإعدادات وحالة دوران الأحاديث، حتى لا تعرف حالة التطبيق
/// تفاصيل التخزين. كل مفتاح يُقرأ في محاولة مستقلة: تلف قيمة
/// واحدة (إعدادات لا تُفكّ مثلًا) لا يمسح بقية القيم، فحدّ
/// القضاء التلقائي ودوران الأحاديث يبقيان. الفشل في الكتابة
/// يُسجَّل ويعيد false: تستمر الجلسة الحالية بالقيم في الذاكرة.
class PreferencesStore {
  const PreferencesStore();

  static const _settingsKey = 'app_settings_v1';
  static const _onboardingKey = 'onboarding_completed_v1';
  static const _hadithRotationKey = 'hadith_rotation_v1';
  static const _autoQadaSinceKey = 'auto_qada_since_v1';
  static const _autoQadaLastSyncKey = 'auto_qada_last_sync_v1';
  static const _autoQadaCatchUpNoticeKey = 'auto_qada_catch_up_notice_count_v1';
  static const _autoQadaCatchUpDeferredCountKey =
      'auto_qada_catch_up_deferred_count_v1';
  static const _autoQadaCatchUpDeferredSinceKey =
      'auto_qada_catch_up_deferred_since_v1';

  /// [reloadFromDisk] عند عودة الواجهة للمقدمة: isolate
  /// الخلفية (إعادة جدولة تغيّر المنطقة الزمنية) قد كتبت
  /// رسالة فوائت أو دوران أحاديث أو علامة مزامنة بعد تحميل
  /// هذه النسخة، وذاكرة SharedPreferences هنا لا تراها دون
  /// إعادة تحميل صريحة من القرص.
  Future<StoredPreferences> load({bool reloadFromDisk = false}) async {
    AppSettings? settings;
    var hadSavedSettings = false;
    bool? onboardingCompleted;
    HadithRotationState? hadithRotation;
    DateTime? autoQadaSince;
    DateTime? autoQadaLastSyncAt;
    var autoQadaCatchUpNoticeCount = 0;
    var autoQadaCatchUpDeferredCount = 0;
    DateTime? autoQadaCatchUpDeferredSince;
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      if (reloadFromDisk) await prefs.reload();
    } catch (e, stack) {
      logAppError('فتح التفضيلات المحفوظة', e, stack);
      return (
        settings: null,
        hadSavedSettings: false,
        onboardingCompleted: null,
        hadithRotation: null,
        autoQadaSince: null,
        autoQadaLastSyncAt: null,
        autoQadaCatchUpNoticeCount: 0,
        autoQadaCatchUpDeferredCount: 0,
        autoQadaCatchUpDeferredSince: null,
      );
    }
    // كل مفتاح بمحاولته: قيمة تالفة أو من نوع خاطئ تسقط وحدها.
    try {
      final rawSettings = prefs.getString(_settingsKey);
      if (rawSettings != null) {
        hadSavedSettings = true;
        settings = AppSettings.fromJson(
          jsonDecode(rawSettings) as Map<String, dynamic>,
        );
      }
    } catch (e, stack) {
      logAppError('قراءة الإعدادات المحفوظة', e, stack);
      // إعدادات تالفة: نكمل بالافتراضيات دون مساس بالبقية.
    }
    try {
      onboardingCompleted = prefs.getBool(_onboardingKey);
    } catch (e, stack) {
      logAppError('قراءة علم إتمام الإعداد', e, stack);
    }
    try {
      final rawAutoQadaSince = prefs.getInt(_autoQadaSinceKey);
      if (rawAutoQadaSince != null) {
        autoQadaSince = DateTime.fromMillisecondsSinceEpoch(rawAutoQadaSince);
      }
    } catch (e, stack) {
      logAppError('قراءة حدّ الإضافة التلقائية للقضاء', e, stack);
    }
    try {
      final rawLastSync = prefs.getInt(_autoQadaLastSyncKey);
      if (rawLastSync != null) {
        autoQadaLastSyncAt = DateTime.fromMillisecondsSinceEpoch(rawLastSync);
      }
    } catch (e, stack) {
      logAppError('قراءة آخر مزامنة للإضافة التلقائية للقضاء', e, stack);
    }
    try {
      final rawNoticeCount = prefs.getInt(_autoQadaCatchUpNoticeKey);
      if (rawNoticeCount != null && rawNoticeCount > 0) {
        autoQadaCatchUpNoticeCount = rawNoticeCount;
      }
    } catch (e, stack) {
      logAppError('قراءة رسالة فوائت فترة الغياب', e, stack);
    }
    try {
      final rawDeferredCount = prefs.getInt(_autoQadaCatchUpDeferredCountKey);
      if (rawDeferredCount != null && rawDeferredCount > 0) {
        autoQadaCatchUpDeferredCount = rawDeferredCount;
      }
      final rawDeferredSince = prefs.getInt(_autoQadaCatchUpDeferredSinceKey);
      if (rawDeferredSince != null) {
        autoQadaCatchUpDeferredSince = DateTime.fromMillisecondsSinceEpoch(
          rawDeferredSince,
        );
      }
    } catch (e, stack) {
      logAppError('قراءة فوائت فترة غياب تنتظر اكتمال المزامنة', e, stack);
    }
    try {
      final rawRotation = prefs.getString(_hadithRotationKey);
      if (rawRotation != null) {
        hadithRotation = HadithRotationState.fromJson(
          jsonDecode(rawRotation) as Map<String, dynamic>,
        );
      }
    } catch (e, stack) {
      logAppError('قراءة دوران الأحاديث المحفوظ', e, stack);
    }
    return (
      settings: settings,
      hadSavedSettings: hadSavedSettings,
      onboardingCompleted: onboardingCompleted,
      hadithRotation: hadithRotation,
      autoQadaSince: autoQadaSince,
      autoQadaLastSyncAt: autoQadaLastSyncAt,
      autoQadaCatchUpNoticeCount: autoQadaCatchUpNoticeCount,
      autoQadaCatchUpDeferredCount: autoQadaCatchUpDeferredCount,
      autoQadaCatchUpDeferredSince: autoQadaCatchUpDeferredSince,
    );
  }

  /// كتابة واحدة مع فحص نتيجة المنصة: إعادة false منها فشل
  /// صامت في [SharedPreferences] يجب ألا يمرّ دون تسجيل.
  Future<bool> _save(
    String what,
    Future<bool> Function(SharedPreferences prefs) write,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (await write(prefs)) return true;
      logAppError(what, StateError('رفضت المنصة الكتابة (false)'));
      return false;
    } catch (e, stack) {
      logAppError(what, e, stack);
      // الحفظ فشل؛ القيمة تعمل في هذه الجلسة على الأقل.
      return false;
    }
  }

  Future<bool> saveSettings(AppSettings settings) => _save(
    'حفظ الإعدادات',
    (prefs) => prefs.setString(_settingsKey, jsonEncode(settings.toJson())),
  );

  Future<bool> saveOnboardingCompleted() => _save(
    'حفظ علم إتمام الإعداد',
    (prefs) => prefs.setBool(_onboardingKey, true),
  );

  void persistOnboardingCompleted() {
    saveOnboardingCompleted();
  }

  Future<bool> saveAutoQadaSince(DateTime since) => _save(
    'حفظ حدّ الإضافة التلقائية للقضاء',
    (prefs) => prefs.setInt(_autoQadaSinceKey, since.millisecondsSinceEpoch),
  );

  Future<bool> saveAutoQadaLastSyncAt(DateTime lastSyncAt) => _save(
    'حفظ آخر مزامنة للإضافة التلقائية للقضاء',
    (prefs) =>
        prefs.setInt(_autoQadaLastSyncKey, lastSyncAt.millisecondsSinceEpoch),
  );

  Future<bool> saveAutoQadaCatchUpNoticeCount(int count) => _save(
    'حفظ رسالة فوائت فترة الغياب',
    (prefs) => prefs.setInt(_autoQadaCatchUpNoticeKey, count < 0 ? 0 : count),
  );

  Future<bool> saveAutoQadaCatchUpDeferred({
    required int count,
    required DateTime? since,
  }) => _save('حفظ فوائت فترة غياب تنتظر اكتمال المزامنة', (prefs) async {
    final countSaved = await prefs.setInt(
      _autoQadaCatchUpDeferredCountKey,
      count < 0 ? 0 : count,
    );
    final sinceSaved = since == null
        ? await prefs.remove(_autoQadaCatchUpDeferredSinceKey)
        : await prefs.setInt(
            _autoQadaCatchUpDeferredSinceKey,
            since.millisecondsSinceEpoch,
          );
    return countSaved && sinceSaved;
  });

  Future<bool> saveHadithRotation(HadithRotationState rotation) => _save(
    'حفظ دوران الأحاديث',
    (prefs) =>
        prefs.setString(_hadithRotationKey, jsonEncode(rotation.toJson())),
  );

  /// لقطة خام قبل استيراد نسخة. لا إعادة تحميل من القرص:
  /// هذه الـisolate وحدها تكتب الإعدادات وعلم الإعداد،
  /// وذاكرتها أحدث مما قد يكون لم يُفلش إلى القرص بعد.
  Future<PreferencesSnapshot> snapshotForRestore() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      settingsJson: prefs.getString(_settingsKey),
      onboardingCompleted: prefs.getBool(_onboardingKey),
    );
  }

  /// كتابة إعدادات النسخة المستوردة وعلم إتمام الإعداد مع
  /// فحص نتيجة المنصة وقراءة تحقق لكل قيمة. يعيد false عند
  /// أي فشل، وقد يكون بعضها كُتب فعلًا؛ التعويض عندها
  /// بـ[restoreSnapshot] مسؤولية المستدعي.
  Future<bool> writeRestorePreferences(AppSettings settings) async {
    final settingsJson = jsonEncode(settings.toJson());
    final settingsOk = await _saveChecked(
      'حفظ إعدادات النسخة المستوردة',
      (prefs) => prefs.setString(_settingsKey, settingsJson),
      (prefs) => prefs.getString(_settingsKey) == settingsJson,
    );
    final onboardingOk = await _saveChecked(
      'حفظ علم إتمام الإعداد',
      (prefs) => prefs.setBool(_onboardingKey, true),
      (prefs) => prefs.getBool(_onboardingKey) == true,
    );
    return settingsOk && onboardingOk;
  }

  /// استرجاع لقطة [snapshotForRestore] حرفيًا (حذف ما كان
  /// غائبًا)، مع فحص كل قيمة. يعيد true إن عاد كل شيء.
  Future<bool> restoreSnapshot(PreferencesSnapshot snapshot) async {
    final settingsJson = snapshot.settingsJson;
    final settingsOk = await _saveChecked(
      'استرجاع الإعدادات السابقة',
      (prefs) => settingsJson == null
          ? prefs.remove(_settingsKey)
          : prefs.setString(_settingsKey, settingsJson),
      (prefs) => prefs.getString(_settingsKey) == settingsJson,
    );
    final onboarding = snapshot.onboardingCompleted;
    final onboardingOk = await _saveChecked(
      'استرجاع علم إتمام الإعداد السابق',
      (prefs) => onboarding == null
          ? prefs.remove(_onboardingKey)
          : prefs.setBool(_onboardingKey, onboarding),
      (prefs) => prefs.getBool(_onboardingKey) == onboarding,
    );
    return settingsOk && onboardingOk;
  }

  /// كتابة لا تُعدّ ناجحة إلا بنجاح المنصة وبقراءة تحقق
  /// تطابق المطلوب؛ فشل أيهما يُسجَّل ويعيد false.
  Future<bool> _saveChecked(
    String what,
    Future<bool> Function(SharedPreferences prefs) write,
    bool Function(SharedPreferences prefs) verify,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!await write(prefs)) {
        logAppError(what, StateError('رفضت المنصة الكتابة (false)'));
        return false;
      }
      if (!verify(prefs)) {
        logAppError(what, StateError('قراءة التحقق لا تطابق المكتوب'));
        return false;
      }
      return true;
    } catch (e, stack) {
      logAppError(what, e, stack);
      return false;
    }
  }
}
