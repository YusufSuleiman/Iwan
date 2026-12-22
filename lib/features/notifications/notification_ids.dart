// معرّفات إشعارات بنيوية بلا هاش: كل نوع في نطاق مستقل، وداخل
// النطاق يُرمَّز التاريخ والصلاة والخانة ترميزًا واحدًا لواحد،
// فلا تصادم نظريًا ولا عمليًا داخل أفق الجدولة أو بعده بقرون.
//
// النطاقات (كلها داخل ٣١ بت موجب كما تتطلب أندرويد):
// - تذكيرات الصلاة: 100,000,000 + ترتيب اليوم × ١٩٢ + الصلاة × ٣٢ + الخانة
// - تذكير القضاء:   300,000,000 + ترتيب اليوم
// - العبادات:       400,000,000 + النوع × 50,000,000 + ترتيب اليوم/الشهر
import '../prayer_times/prayer_models.dart' show PrayerId;

/// ترتيب يوم [dateKey] (yyyy-MM-dd) منذ ٢٠٢٠-٠١-٠١؛ سالب قبله.
int dayOrdinal(String dateKey) {
  final parts = dateKey.split('-');
  if (parts.length != 3) return 0;
  final year = int.tryParse(parts[0]) ?? 2020;
  final month = int.tryParse(parts[1]) ?? 1;
  final day = int.tryParse(parts[2]) ?? 1;
  return DateTime.utc(year, month, day).difference(DateTime.utc(2020)).inDays;
}

const prayerReminderIdBase = 100000000;
const qadaReminderIdBase = 300000000;
const worshipReminderIdBase = 400000000;

/// أقصى خانات مرمّزة لصلاة واحدة؛ يفوق maxReminderSlots بهامش.
const reminderSlotsPerPrayer = 32;

int prayerReminderId(String dateKey, PrayerId prayer, int slot) =>
    prayerReminderIdBase +
    dayOrdinal(dateKey) * (PrayerId.values.length * reminderSlotsPerPrayer) +
    prayer.index * reminderSlotsPerPrayer +
    slot.clamp(0, reminderSlotsPerPrayer - 1);

int qadaReminderIdFor(String dateKey) =>
    qadaReminderIdBase + dayOrdinal(dateKey);

/// أنواع تذكيرات العبادات بترتيب نطاقاتها.
enum WorshipReminderKind { fasting, charityWeek, charityMonth, wird }

int worshipReminderIdFor(WorshipReminderKind kind, String dateOrMonthKey) {
  final ordinal = kind == WorshipReminderKind.charityMonth
      ? _monthOrdinal(dateOrMonthKey)
      : dayOrdinal(dateOrMonthKey);
  return worshipReminderIdBase + kind.index * 50000000 + ordinal;
}

int _monthOrdinal(String monthKey) {
  final parts = monthKey.split('-');
  if (parts.length < 2) return 0;
  final year = int.tryParse(parts[0]) ?? 2020;
  final month = int.tryParse(parts[1]) ?? 1;
  return (year - 2020) * 12 + (month - 1);
}
