// مدن عربية مضمّنة بإحداثياتها: بحث بالعربية دون إنترنت،
// وتعمل مع مصدرَي المواقيت (إحداثيات للحساب المحلي وAPI،
// واسم إنجليزي احتياطيًا لخدمة AlAdhan).
import '../prayer_times/prayer_models.dart';

class CityOption {
  const CityOption({
    required this.arabicName,
    required this.arabicCountry,
    required this.englishName,
    required this.englishCountry,
    required this.latitude,
    required this.longitude,
    this.aliases = const [],
  });

  final String arabicName;
  final String arabicCountry;
  final String englishName;
  final String englishCountry;
  final double latitude;
  final double longitude;
  final List<String> aliases;

  String get label => '$arabicName، $arabicCountry';

  /// تطبيق المدينة على الإعدادات: وضع يدوي مع إحداثياتها في
  /// حقل المدينة المستقل (والقديم المشترك لتوافق النسخ)،
  /// فلا يعود الحساب المحلي لاحتياط القاهرة لمدينة أخرى،
  /// وإحداثيات GPS المحفوظة تبقى للعودة لوضعها.
  AppSettings applyTo(AppSettings settings) => settings.copyWith(
    locationMode: LocationMode.manual,
    city: englishName,
    country: englishCountry,
    latitude: latitude,
    longitude: longitude,
    cityLatitude: latitude,
    cityLongitude: longitude,
  );

  bool matchesSettings(AppSettings settings) =>
      settings.locationMode == LocationMode.manual &&
      settings.city.toLowerCase() == englishName.toLowerCase() &&
      settings.country.toLowerCase() == englishCountry.toLowerCase();
}

/// تطبيع عربي خفيف للبحث: تجاهل التشكيل واختلافات الهمزة
/// والتاء المربوطة والألف المقصورة، حتى يجد «الاسكندريه»
/// مدينة «الإسكندرية».
String normalizeArabic(String input) {
  final buffer = StringBuffer();
  for (final rune in input.trim().toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    if (rune >= 0x064B && rune <= 0x0652) continue; // تشكيل
    buffer.write(switch (char) {
      'إ' || 'أ' || 'آ' => 'ا',
      'ة' => 'ه',
      'ى' => 'ي',
      'ؤ' => 'و',
      'ئ' => 'ي',
      _ => char,
    });
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ');
}

List<CityOption> searchCities(String query) {
  final normalized = normalizeArabic(query);
  if (normalized.isEmpty) return arabCities;
  return [
    for (final city in arabCities)
      if (normalizeArabic(city.arabicName).contains(normalized) ||
          normalizeArabic(city.arabicCountry).contains(normalized) ||
          city.englishName.toLowerCase().contains(normalized) ||
          city.aliases.any(
            (alias) => normalizeArabic(alias).contains(normalized),
          ))
        city,
  ];
}

CityOption? cityForSettings(AppSettings settings) {
  for (final city in arabCities) {
    if (city.matchesSettings(settings)) return city;
  }
  return null;
}

/// مدينة القائمة باسمها الإنجليزي بصرف النظر عن وضع الموقع
/// الحالي؛ للتبديل من GPS لليدوي فيأخذ المدينة المحفوظة
/// بإحداثياتها لا إحداثيات GPS الباقية.
CityOption? cityByEnglishName(String city, String country) {
  for (final option in arabCities) {
    if (option.englishName.toLowerCase() == city.trim().toLowerCase() &&
        option.englishCountry.toLowerCase() == country.trim().toLowerCase()) {
      return option;
    }
  }
  return null;
}

const arabCities = <CityOption>[
  // مصر
  CityOption(
    arabicName: 'القاهرة',
    arabicCountry: 'مصر',
    englishName: 'Cairo',
    englishCountry: 'Egypt',
    latitude: 30.0444,
    longitude: 31.2357,
  ),
  CityOption(
    arabicName: 'الجيزة',
    arabicCountry: 'مصر',
    englishName: 'Giza',
    englishCountry: 'Egypt',
    latitude: 30.0131,
    longitude: 31.2089,
  ),
  CityOption(
    arabicName: 'الإسكندرية',
    arabicCountry: 'مصر',
    englishName: 'Alexandria',
    englishCountry: 'Egypt',
    latitude: 31.2001,
    longitude: 29.9187,
    aliases: ['اسكندرية'],
  ),
  CityOption(
    arabicName: 'المنصورة',
    arabicCountry: 'مصر',
    englishName: 'Mansoura',
    englishCountry: 'Egypt',
    latitude: 31.0409,
    longitude: 31.3785,
  ),
  CityOption(
    arabicName: 'طنطا',
    arabicCountry: 'مصر',
    englishName: 'Tanta',
    englishCountry: 'Egypt',
    latitude: 30.7865,
    longitude: 31.0004,
  ),
  CityOption(
    arabicName: 'الزقازيق',
    arabicCountry: 'مصر',
    englishName: 'Zagazig',
    englishCountry: 'Egypt',
    latitude: 30.5877,
    longitude: 31.5020,
  ),
  CityOption(
    arabicName: 'الإسماعيلية',
    arabicCountry: 'مصر',
    englishName: 'Ismailia',
    englishCountry: 'Egypt',
    latitude: 30.5965,
    longitude: 32.2715,
  ),
  CityOption(
    arabicName: 'بورسعيد',
    arabicCountry: 'مصر',
    englishName: 'Port Said',
    englishCountry: 'Egypt',
    latitude: 31.2653,
    longitude: 32.3019,
  ),
  CityOption(
    arabicName: 'السويس',
    arabicCountry: 'مصر',
    englishName: 'Suez',
    englishCountry: 'Egypt',
    latitude: 29.9668,
    longitude: 32.5498,
  ),
  CityOption(
    arabicName: 'الفيوم',
    arabicCountry: 'مصر',
    englishName: 'Faiyum',
    englishCountry: 'Egypt',
    latitude: 29.3084,
    longitude: 30.8428,
  ),
  CityOption(
    arabicName: 'بني سويف',
    arabicCountry: 'مصر',
    englishName: 'Beni Suef',
    englishCountry: 'Egypt',
    latitude: 29.0661,
    longitude: 31.0994,
  ),
  CityOption(
    arabicName: 'المنيا',
    arabicCountry: 'مصر',
    englishName: 'Minya',
    englishCountry: 'Egypt',
    latitude: 28.1099,
    longitude: 30.7503,
  ),
  CityOption(
    arabicName: 'أسيوط',
    arabicCountry: 'مصر',
    englishName: 'Asyut',
    englishCountry: 'Egypt',
    latitude: 27.1809,
    longitude: 31.1837,
  ),
  CityOption(
    arabicName: 'سوهاج',
    arabicCountry: 'مصر',
    englishName: 'Sohag',
    englishCountry: 'Egypt',
    latitude: 26.5570,
    longitude: 31.6948,
  ),
  CityOption(
    arabicName: 'قنا',
    arabicCountry: 'مصر',
    englishName: 'Qena',
    englishCountry: 'Egypt',
    latitude: 26.1551,
    longitude: 32.7160,
  ),
  CityOption(
    arabicName: 'الأقصر',
    arabicCountry: 'مصر',
    englishName: 'Luxor',
    englishCountry: 'Egypt',
    latitude: 25.6872,
    longitude: 32.6396,
  ),
  CityOption(
    arabicName: 'أسوان',
    arabicCountry: 'مصر',
    englishName: 'Aswan',
    englishCountry: 'Egypt',
    latitude: 24.0889,
    longitude: 32.8998,
  ),
  CityOption(
    arabicName: 'الغردقة',
    arabicCountry: 'مصر',
    englishName: 'Hurghada',
    englishCountry: 'Egypt',
    latitude: 27.2579,
    longitude: 33.8116,
  ),
  CityOption(
    arabicName: 'شرم الشيخ',
    arabicCountry: 'مصر',
    englishName: 'Sharm El Sheikh',
    englishCountry: 'Egypt',
    latitude: 27.9158,
    longitude: 34.3300,
  ),
  CityOption(
    arabicName: 'دمياط',
    arabicCountry: 'مصر',
    englishName: 'Damietta',
    englishCountry: 'Egypt',
    latitude: 31.4175,
    longitude: 31.8144,
  ),
  CityOption(
    arabicName: 'بنها',
    arabicCountry: 'مصر',
    englishName: 'Benha',
    englishCountry: 'Egypt',
    latitude: 30.4667,
    longitude: 31.1833,
  ),
  CityOption(
    arabicName: 'شبين الكوم',
    arabicCountry: 'مصر',
    englishName: 'Shebin El Kom',
    englishCountry: 'Egypt',
    latitude: 30.5549,
    longitude: 31.0076,
  ),
  CityOption(
    arabicName: 'كفر الشيخ',
    arabicCountry: 'مصر',
    englishName: 'Kafr El Sheikh',
    englishCountry: 'Egypt',
    latitude: 31.1107,
    longitude: 30.9388,
  ),
  CityOption(
    arabicName: 'دمنهور',
    arabicCountry: 'مصر',
    englishName: 'Damanhur',
    englishCountry: 'Egypt',
    latitude: 31.0341,
    longitude: 30.4682,
  ),
  CityOption(
    arabicName: 'العريش',
    arabicCountry: 'مصر',
    englishName: 'Arish',
    englishCountry: 'Egypt',
    latitude: 31.1313,
    longitude: 33.7984,
  ),
  // السعودية والخليج
  CityOption(
    arabicName: 'مكة المكرمة',
    arabicCountry: 'السعودية',
    englishName: 'Mecca',
    englishCountry: 'Saudi Arabia',
    latitude: 21.4225,
    longitude: 39.8262,
    aliases: ['مكة'],
  ),
  CityOption(
    arabicName: 'المدينة المنورة',
    arabicCountry: 'السعودية',
    englishName: 'Medina',
    englishCountry: 'Saudi Arabia',
    latitude: 24.4672,
    longitude: 39.6111,
    aliases: ['المدينة'],
  ),
  CityOption(
    arabicName: 'الرياض',
    arabicCountry: 'السعودية',
    englishName: 'Riyadh',
    englishCountry: 'Saudi Arabia',
    latitude: 24.7136,
    longitude: 46.6753,
  ),
  CityOption(
    arabicName: 'جدة',
    arabicCountry: 'السعودية',
    englishName: 'Jeddah',
    englishCountry: 'Saudi Arabia',
    latitude: 21.4858,
    longitude: 39.1925,
  ),
  CityOption(
    arabicName: 'الدمام',
    arabicCountry: 'السعودية',
    englishName: 'Dammam',
    englishCountry: 'Saudi Arabia',
    latitude: 26.4207,
    longitude: 50.0888,
  ),
  CityOption(
    arabicName: 'الكويت',
    arabicCountry: 'الكويت',
    englishName: 'Kuwait City',
    englishCountry: 'Kuwait',
    latitude: 29.3759,
    longitude: 47.9774,
  ),
  CityOption(
    arabicName: 'الدوحة',
    arabicCountry: 'قطر',
    englishName: 'Doha',
    englishCountry: 'Qatar',
    latitude: 25.2854,
    longitude: 51.5310,
  ),
  CityOption(
    arabicName: 'دبي',
    arabicCountry: 'الإمارات',
    englishName: 'Dubai',
    englishCountry: 'United Arab Emirates',
    latitude: 25.2048,
    longitude: 55.2708,
  ),
  CityOption(
    arabicName: 'أبوظبي',
    arabicCountry: 'الإمارات',
    englishName: 'Abu Dhabi',
    englishCountry: 'United Arab Emirates',
    latitude: 24.4539,
    longitude: 54.3773,
  ),
  CityOption(
    arabicName: 'الشارقة',
    arabicCountry: 'الإمارات',
    englishName: 'Sharjah',
    englishCountry: 'United Arab Emirates',
    latitude: 25.3463,
    longitude: 55.4209,
  ),
  CityOption(
    arabicName: 'مسقط',
    arabicCountry: 'عُمان',
    englishName: 'Muscat',
    englishCountry: 'Oman',
    latitude: 23.5880,
    longitude: 58.3829,
  ),
  CityOption(
    arabicName: 'المنامة',
    arabicCountry: 'البحرين',
    englishName: 'Manama',
    englishCountry: 'Bahrain',
    latitude: 26.2285,
    longitude: 50.5860,
  ),
  // الشام والعراق
  CityOption(
    arabicName: 'عمّان',
    arabicCountry: 'الأردن',
    englishName: 'Amman',
    englishCountry: 'Jordan',
    latitude: 31.9454,
    longitude: 35.9284,
  ),
  CityOption(
    arabicName: 'القدس',
    arabicCountry: 'فلسطين',
    englishName: 'Jerusalem',
    englishCountry: 'Palestine',
    latitude: 31.7683,
    longitude: 35.2137,
  ),
  CityOption(
    arabicName: 'غزة',
    arabicCountry: 'فلسطين',
    englishName: 'Gaza',
    englishCountry: 'Palestine',
    latitude: 31.5017,
    longitude: 34.4668,
  ),
  CityOption(
    arabicName: 'بيروت',
    arabicCountry: 'لبنان',
    englishName: 'Beirut',
    englishCountry: 'Lebanon',
    latitude: 33.8938,
    longitude: 35.5016,
  ),
  CityOption(
    arabicName: 'دمشق',
    arabicCountry: 'سوريا',
    englishName: 'Damascus',
    englishCountry: 'Syria',
    latitude: 33.5138,
    longitude: 36.2765,
  ),
  CityOption(
    arabicName: 'حلب',
    arabicCountry: 'سوريا',
    englishName: 'Aleppo',
    englishCountry: 'Syria',
    latitude: 36.2021,
    longitude: 37.1343,
  ),
  CityOption(
    arabicName: 'بغداد',
    arabicCountry: 'العراق',
    englishName: 'Baghdad',
    englishCountry: 'Iraq',
    latitude: 33.3152,
    longitude: 44.3661,
  ),
  CityOption(
    arabicName: 'البصرة',
    arabicCountry: 'العراق',
    englishName: 'Basra',
    englishCountry: 'Iraq',
    latitude: 30.5085,
    longitude: 47.7804,
  ),
  CityOption(
    arabicName: 'أربيل',
    arabicCountry: 'العراق',
    englishName: 'Erbil',
    englishCountry: 'Iraq',
    latitude: 36.1901,
    longitude: 44.0094,
  ),
  // شمال أفريقيا واليمن والسودان
  CityOption(
    arabicName: 'الخرطوم',
    arabicCountry: 'السودان',
    englishName: 'Khartoum',
    englishCountry: 'Sudan',
    latitude: 15.5007,
    longitude: 32.5599,
  ),
  CityOption(
    arabicName: 'طرابلس',
    arabicCountry: 'ليبيا',
    englishName: 'Tripoli',
    englishCountry: 'Libya',
    latitude: 32.8966,
    longitude: 13.1300,
  ),
  CityOption(
    arabicName: 'بنغازي',
    arabicCountry: 'ليبيا',
    englishName: 'Benghazi',
    englishCountry: 'Libya',
    latitude: 32.1167,
    longitude: 20.0667,
  ),
  CityOption(
    arabicName: 'تونس',
    arabicCountry: 'تونس',
    englishName: 'Tunis',
    englishCountry: 'Tunisia',
    latitude: 36.8065,
    longitude: 10.1815,
  ),
  CityOption(
    arabicName: 'الجزائر',
    arabicCountry: 'الجزائر',
    englishName: 'Algiers',
    englishCountry: 'Algeria',
    latitude: 36.7538,
    longitude: 3.0588,
  ),
  CityOption(
    arabicName: 'الرباط',
    arabicCountry: 'المغرب',
    englishName: 'Rabat',
    englishCountry: 'Morocco',
    latitude: 34.0209,
    longitude: -6.8416,
  ),
  CityOption(
    arabicName: 'الدار البيضاء',
    arabicCountry: 'المغرب',
    englishName: 'Casablanca',
    englishCountry: 'Morocco',
    latitude: 33.5731,
    longitude: -7.5898,
  ),
  CityOption(
    arabicName: 'نواكشوط',
    arabicCountry: 'موريتانيا',
    englishName: 'Nouakchott',
    englishCountry: 'Mauritania',
    latitude: 18.0735,
    longitude: -15.9582,
  ),
  CityOption(
    arabicName: 'صنعاء',
    arabicCountry: 'اليمن',
    englishName: 'Sanaa',
    englishCountry: 'Yemen',
    latitude: 15.3694,
    longitude: 44.1910,
  ),
  CityOption(
    arabicName: 'عدن',
    arabicCountry: 'اليمن',
    englishName: 'Aden',
    englishCountry: 'Yemen',
    latitude: 12.7855,
    longitude: 45.0187,
  ),
];
