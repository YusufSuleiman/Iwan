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

  Future<StoredPreferences> load() async {
    AppSettings? settings;
    var hadSavedSettings = false;
    bool? onboardingCompleted;
    HadithRotationState? hadithRotation;
    DateTime? autoQadaSince;
    final SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (e, stack) {
      logAppError('فتح التفضيلات المحفوظة', e, stack);
      return (
        settings: null,
        hadSavedSettings: false,
        onboardingCompleted: null,
        hadithRotation: null,
        autoQadaSince: null,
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

  Future<bool> saveHadithRotation(HadithRotationState rotation) => _save(
    'حفظ دوران الأحاديث',
    (prefs) =>
        prefs.setString(_hadithRotationKey, jsonEncode(rotation.toJson())),
  );
}
