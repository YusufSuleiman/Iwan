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
/// تفاصيل التخزين. الفشل في القراءة يعيد قيمًا فارغة، والفشل في
/// الكتابة صامت عمدًا: تستمر الجلسة الحالية بالقيم في الذاكرة.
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
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawSettings = prefs.getString(_settingsKey);
      if (rawSettings != null) {
        hadSavedSettings = true;
        settings = AppSettings.fromJson(
          jsonDecode(rawSettings) as Map<String, dynamic>,
        );
      }
      onboardingCompleted = prefs.getBool(_onboardingKey);
      final rawAutoQadaSince = prefs.getInt(_autoQadaSinceKey);
      if (rawAutoQadaSince != null) {
        final stored = DateTime.fromMillisecondsSinceEpoch(rawAutoQadaSince);
        // حدّ التفعيل بداية يومه دائمًا. نسخ سابقة حفظته لحظة
        // إنهاء الإعداد، فبقيت فوائت ذلك اليوم قبل اللحظة
        // خارج الإضافة التلقائية للأبد؛ يُطبَّع المحفوظ هنا.
        autoQadaSince = DateTime(stored.year, stored.month, stored.day);
        if (autoQadaSince != stored) {
          await prefs.setInt(
            _autoQadaSinceKey,
            autoQadaSince.millisecondsSinceEpoch,
          );
        }
      }
      final rawRotation = prefs.getString(_hadithRotationKey);
      if (rawRotation != null) {
        hadithRotation = HadithRotationState.fromJson(
          jsonDecode(rawRotation) as Map<String, dynamic>,
        );
      }
    } catch (e, stack) {
      logAppError('قراءة الإعدادات المحفوظة', e, stack);
      // إعدادات تالفة: نكمل بالافتراضيات.
    }
    return (
      settings: settings,
      hadSavedSettings: hadSavedSettings,
      onboardingCompleted: onboardingCompleted,
      hadithRotation: hadithRotation,
      autoQadaSince: autoQadaSince,
    );
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    } catch (e, stack) {
      logAppError('حفظ الإعدادات', e, stack);
      // الحفظ فشل؛ الإعداد يعمل في هذه الجلسة على الأقل.
    }
  }

  Future<void> saveOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingKey, true);
    } catch (_) {
      // الحفظ فشل؛ لن تظهر شاشة الإعداد في هذه الجلسة على الأقل.
    }
  }

  void persistOnboardingCompleted() {
    saveOnboardingCompleted();
  }

  Future<void> saveAutoQadaSince(DateTime since) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_autoQadaSinceKey, since.millisecondsSinceEpoch);
    } catch (e, stack) {
      logAppError('حفظ حدّ الإضافة التلقائية للقضاء', e, stack);
    }
  }

  Future<void> saveHadithRotation(HadithRotationState rotation) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_hadithRotationKey, jsonEncode(rotation.toJson()));
    } catch (e, stack) {
      logAppError('حفظ دوران الأحاديث', e, stack);
      // حفظ الدوران فشل؛ التعيينات تعمل في هذه الجلسة.
    }
  }
}
