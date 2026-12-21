// بيانات أحاديث تنبيهات الصلاة: ترغيب (٤١) وترهيب (١٥).
// لا قائمة تصفح في التطبيق؛ تظهر في التنبيهات فقط.
// المصادر محصورة في الصحيحين والسنن الأربعة، والتخريج
// الكامل في وثيقة المجموعة المرافقة للمشروع.
import '../prayer_times/prayer_models.dart';

enum HadithTone { encouragement, warning }

enum HadithCategory {
  general,
  adhan,
  mosque,
  jamaah,
  fajr,
  fajrAsr,
  dhuhr,
  asr,
  maghrib,
  isha,
  jumuah,
  qada,
}

class PrayerHadith {
  const PrayerHadith({
    required this.id,
    required this.text,
    required this.source,
    required this.tone,
    required this.category,
    this.note,
    this.sunnah = false,
  });

  final String id;
  final String text;
  final String source;
  final HadithTone tone;
  final HadithCategory category;

  /// شرح أو سياق خارج لفظ الحديث.
  final String? note;

  /// حديث سنة/نافلة: يُوسم حتى لا يُفهم فرضًا، ولا يظهر
  /// إلا في التنبيهات المبكرة.
  final bool sunnah;

  bool get mosqueOrJamaah =>
      category == HadithCategory.mosque || category == HadithCategory.jamaah;

  /// هل يصلح لصلاة بعينها في يوم بعينه؟
  bool appliesTo(PrayerId prayer, DateTime date) {
    // أثقل الصلاة على المنافقين: العشاء والفجر معًا.
    if (id == 'w5') {
      return prayer == PrayerId.isha || prayer == PrayerId.fajr;
    }
    switch (category) {
      case HadithCategory.general:
      case HadithCategory.adhan:
      case HadithCategory.mosque:
      case HadithCategory.jamaah:
        return true;
      case HadithCategory.fajr:
        return prayer == PrayerId.fajr;
      case HadithCategory.fajrAsr:
        return prayer == PrayerId.fajr || prayer == PrayerId.asr;
      case HadithCategory.dhuhr:
        return prayer == PrayerId.dhuhr;
      case HadithCategory.asr:
        return prayer == PrayerId.asr;
      case HadithCategory.maghrib:
        return prayer == PrayerId.maghrib;
      case HadithCategory.isha:
        return prayer == PrayerId.isha;
      case HadithCategory.jumuah:
        return prayer == PrayerId.dhuhr && date.weekday == DateTime.friday;
      case HadithCategory.qada:
        return false;
    }
  }

  /// سطر الحديث كما يظهر في التنبيه.
  String get line =>
      'قال ﷺ: $text ($source)'
      '${note == null ? '' : '\n$note'}'
      '${sunnah ? '\n(سنة)' : ''}';
}

const encouragementHadiths = <PrayerHadith>[
  PrayerHadith(
    id: 'e1',
    text: 'سألتُ النبيَّ ﷺ: أيُّ العملِ أحبُّ إلى اللهِ؟ قال: «الصَّلَاةُ عَلَى وَقْتِهَا». قال: ثم أيٌّ؟ قال: «ثُمَّ بِرُّ الْوَالِدَيْنِ». قال: ثم أيٌّ؟ قال: «ثُمَّ الْجِهَادُ فِي سَبِيلِ اللَّهِ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e2',
    text: '«الصَّلَوَاتُ الْخَمْسُ، وَالْجُمُعَةُ إِلَى الْجُمُعَةِ، وَرَمَضَانُ إِلَى رَمَضَانَ، مُكَفِّرَاتٌ مَا بَيْنَهُنَّ إِذَا اجْتُنِبَتِ الْكَبَائِرُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e3',
    text: '«مَا مِنِ امْرِئٍ مُسْلِمٍ تَحْضُرُهُ صَلَاةٌ مَكْتُوبَةٌ فَيُحْسِنُ وُضُوءَهَا وَخُشُوعَهَا وَرُكُوعَهَا إِلَّا كَانَتْ كَفَّارَةً لِمَا قَبْلَهَا مِنَ الذُّنُوبِ مَا لَمْ يُؤْتِ كَبِيرَةً، وَذَلِكَ الدَّهْرَ كُلَّهُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e4',
    text: '«أَرَأَيْتُمْ لَوْ أَنَّ نَهْرًا بِبَابِ أَحَدِكُمْ يَغْتَسِلُ مِنْهُ كُلَّ يَوْمٍ خَمْسَ مَرَّاتٍ، هَلْ يَبْقَى مِنْ دَرَنِهِ شَيْءٌ؟» قالوا: لا يبقى من درنه شيء. قال: «فَذَلِكَ مَثَلُ الصَّلَوَاتِ الْخَمْسِ، يَمْحُو اللَّهُ بِهِنَّ الْخَطَايَا».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e5',
    text: '«أَلَا أَدُلُّكُمْ عَلَى مَا يَمْحُو اللَّهُ بِهِ الْخَطَايَا وَيَرْفَعُ بِهِ الدَّرَجَاتِ؟» قالوا: بلى يا رسول الله. قال: «إِسْبَاغُ الْوُضُوءِ عَلَى الْمَكَارِهِ، وَكَثْرَةُ الْخُطَا إِلَى الْمَسَاجِدِ، وَانْتِظَارُ الصَّلَاةِ بَعْدَ الصَّلَاةِ، فَذَلِكُمُ الرِّبَاطُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e6',
    text: '«أَقْرَبُ مَا يَكُونُ الْعَبْدُ مِنْ رَبِّهِ وَهُوَ سَاجِدٌ، فَأَكْثِرُوا الدُّعَاءَ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e7',
    text: '«اسْتَقِيمُوا وَلَنْ تُحْصُوا، وَاعْلَمُوا أَنَّ خَيْرَ أَعْمَالِكُمُ الصَّلَاةُ، وَلَا يُحَافِظُ عَلَى الْوُضُوءِ إِلَّا مُؤْمِنٌ».',
    source: 'رواه ابن ماجه',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e8',
    text: '«يَا بِلَالُ، أَقِمِ الصَّلَاةَ، أَرِحْنَا بِهَا».',
    source: 'رواه أبو داود',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e9',
    text: '«مَنْ تَوَضَّأَ فَأَحْسَنَ الْوُضُوءَ ثُمَّ صَلَّى رَكْعَتَيْنِ لَا يُحَدِّثُ فِيهِمَا نَفْسَهُ غُفِرَ لَهُ مَا تَقَدَّمَ مِنْ ذَنْبِهِ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e10',
    text: '«مَنْ صَلَّى اثْنَتَيْ عَشْرَةَ رَكْعَةً فِي يَوْمٍ وَلَيْلَةٍ بُنِيَ لَهُ بِهِنَّ بَيْتٌ فِي الْجَنَّةِ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e11',
    text: '«إِذَا سَمِعْتُمُ النِّدَاءَ فَقُولُوا مِثْلَ مَا يَقُولُ الْمُؤَذِّنُ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
  ),
  PrayerHadith(
    id: 'e12',
    text: '«مَنْ قَالَ حِينَ يَسْمَعُ النِّدَاءَ: اللَّهُمَّ رَبَّ هَذِهِ الدَّعْوَةِ التَّامَّةِ، وَالصَّلَاةِ الْقَائِمَةِ، آتِ مُحَمَّدًا الْوَسِيلَةَ وَالْفَضِيلَةَ، وَابْعَثْهُ مَقَامًا مَحْمُودًا الَّذِي وَعَدْتَهُ، حَلَّتْ لَهُ شَفَاعَتِي يَوْمَ الْقِيَامَةِ».',
    source: 'رواه البخاري',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
  ),
  PrayerHadith(
    id: 'e13',
    text: '«الدُّعَاءُ لَا يُرَدُّ بَيْنَ الْأَذَانِ وَالْإِقَامَةِ».',
    source: 'رواه أبو داود والترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
  ),
  PrayerHadith(
    id: 'e14',
    text: '«مَنْ قَالَ مِثْلَ هَذَا يَقِينًا دَخَلَ الْجَنَّةَ».',
    source: 'رواه النسائي',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
    note: 'المقصود: قول مثل ما يقول المؤذن يقينًا.',
  ),
  PrayerHadith(
    id: 'e15',
    text: '«بَيْنَ كُلِّ أَذَانَيْنِ صَلَاةٌ، بَيْنَ كُلِّ أَذَانَيْنِ صَلَاةٌ، بَيْنَ كُلِّ أَذَانَيْنِ صَلَاةٌ»، ثم قال في الثالثة: «لِمَنْ شَاءَ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
    note: 'الأذانان: الأذان والإقامة. سنة لمن شاء.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e16',
    text: '«لَا يَسْمَعُ مَدَى صَوْتِ الْمُؤَذِّنِ جِنٌّ وَلَا إِنْسٌ وَلَا شَيْءٌ إِلَّا شَهِدَ لَهُ يَوْمَ الْقِيَامَةِ».',
    source: 'رواه البخاري',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
  ),
  PrayerHadith(
    id: 'e17',
    text: '«مَنْ غَدَا إِلَى الْمَسْجِدِ أَوْ رَاحَ أَعَدَّ اللَّهُ لَهُ فِي الْجَنَّةِ نُزُلًا كُلَّمَا غَدَا أَوْ رَاحَ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
  ),
  PrayerHadith(
    id: 'e18',
    text: '«مَنْ تَطَهَّرَ فِي بَيْتِهِ ثُمَّ مَشَى إِلَى بَيْتٍ مِنْ بُيُوتِ اللَّهِ لِيَقْضِيَ فَرِيضَةً مِنْ فَرَائِضِ اللَّهِ، كَانَتْ خَطْوَتَاهُ إِحْدَاهُمَا تَحُطُّ خَطِيئَةً، وَالْأُخْرَى تَرْفَعُ دَرَجَةً».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
  ),
  PrayerHadith(
    id: 'e19',
    text: '«مَنْ تَوَضَّأَ لِلصَّلَاةِ فَأَسْبَغَ الْوُضُوءَ، ثُمَّ مَشَى إِلَى الصَّلَاةِ الْمَكْتُوبَةِ، فَصَلَّاهَا مَعَ النَّاسِ أَوْ مَعَ الْجَمَاعَةِ أَوْ فِي الْمَسْجِدِ، غَفَرَ اللَّهُ لَهُ ذُنُوبَهُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
  ),
  PrayerHadith(
    id: 'e20',
    text: '«مَنْ خَرَجَ مِنْ بَيْتِهِ مُتَطَهِّرًا إِلَى صَلَاةٍ مَكْتُوبَةٍ فَأَجْرُهُ كَأَجْرِ الْحَاجِّ الْمُحْرِمِ، وَمَنْ خَرَجَ إِلَى تَسْبِيحِ الضُّحَى لَا يُنْصِبُهُ إِلَّا إِيَّاهُ فَأَجْرُهُ كَأَجْرِ الْمُعْتَمِرِ، وَصَلَاةٌ عَلَى إِثْرِ صَلَاةٍ لَا لَغْوَ بَيْنَهُمَا كِتَابٌ فِي عِلِّيِّينَ».',
    source: 'رواه أبو داود',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
  ),
  PrayerHadith(
    id: 'e21',
    text: '«الْمَلَائِكَةُ تُصَلِّي عَلَى أَحَدِكُمْ مَا دَامَ فِي مُصَلَّاهُ، مَا لَمْ يُحْدِثْ: اللَّهُمَّ اغْفِرْ لَهُ، اللَّهُمَّ ارْحَمْهُ، لَا يَزَالُ أَحَدُكُمْ فِي صَلَاةٍ مَا دَامَتِ الصَّلَاةُ تَحْبِسُهُ، لَا يَمْنَعُهُ أَنْ يَنْقَلِبَ إِلَى أَهْلِهِ إِلَّا الصَّلَاةُ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
  ),
  PrayerHadith(
    id: 'e22',
    text: '«إِذَا دَخَلَ أَحَدُكُمُ الْمَسْجِدَ فَلَا يَجْلِسْ حَتَّى يُصَلِّيَ رَكْعَتَيْنِ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.mosque,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e23',
    text: '«صَلَاةُ الْجَمَاعَةِ تَفْضُلُ صَلَاةَ الْفَذِّ بِسَبْعٍ وَعِشْرِينَ دَرَجَةً».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.jamaah,
  ),
  PrayerHadith(
    id: 'e24',
    text: '«بَشِّرِ الْمَشَّائِينَ فِي الظُّلَمِ إِلَى الْمَسَاجِدِ بِالنُّورِ التَّامِّ يَوْمَ الْقِيَامَةِ».',
    source: 'رواه أبو داود والترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.jamaah,
  ),
  PrayerHadith(
    id: 'e25',
    text: '«رَكْعَتَا الْفَجْرِ خَيْرٌ مِنَ الدُّنْيَا وَمَا فِيهَا».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajr,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e26',
    text: '«تَفْضُلُ صَلَاةُ الْجَمِيعِ صَلَاةَ أَحَدِكُمْ وَحْدَهُ بِخَمْسٍ وَعِشْرِينَ جُزْءًا، وَتَجْتَمِعُ مَلَائِكَةُ اللَّيْلِ وَمَلَائِكَةُ النَّهَارِ فِي صَلَاةِ الْفَجْرِ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajr,
  ),
  PrayerHadith(
    id: 'e27',
    text: '«مَنْ صَلَّى الْغَدَاةَ فِي جَمَاعَةٍ ثُمَّ قَعَدَ يَذْكُرُ اللَّهَ حَتَّى تَطْلُعَ الشَّمْسُ ثُمَّ صَلَّى رَكْعَتَيْنِ كَانَتْ لَهُ كَأَجْرِ حَجَّةٍ وَعُمْرَةٍ»، قال: قال رسول الله ﷺ: «تَامَّةٍ، تَامَّةٍ، تَامَّةٍ».',
    source: 'رواه الترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajr,
  ),
  PrayerHadith(
    id: 'e28',
    text: '«مَنْ صَلَّى الْبَرْدَيْنِ دَخَلَ الْجَنَّةَ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajrAsr,
    note: 'البردان: الفجر والعصر.',
  ),
  PrayerHadith(
    id: 'e29',
    text: '«لَنْ يَلِجَ النَّارَ أَحَدٌ صَلَّى قَبْلَ طُلُوعِ الشَّمْسِ وَقَبْلَ غُرُوبِهَا»، يعني الفجر والعصر.',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajrAsr,
  ),
  PrayerHadith(
    id: 'e30',
    text: '«يَتَعَاقَبُونَ فِيكُمْ مَلَائِكَةٌ بِاللَّيْلِ وَمَلَائِكَةٌ بِالنَّهَارِ، وَيَجْتَمِعُونَ فِي صَلَاةِ الْفَجْرِ وَصَلَاةِ الْعَصْرِ، ثُمَّ يَعْرُجُ الَّذِينَ بَاتُوا فِيكُمْ، فَيَسْأَلُهُمْ وَهُوَ أَعْلَمُ بِهِمْ: كَيْفَ تَرَكْتُمْ عِبَادِي؟ فَيَقُولُونَ: تَرَكْنَاهُمْ وَهُمْ يُصَلُّونَ، وَأَتَيْنَاهُمْ وَهُمْ يُصَلُّونَ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajrAsr,
  ),
  PrayerHadith(
    id: 'e31',
    text: '«مَنْ حَافَظَ عَلَى أَرْبَعِ رَكَعَاتٍ قَبْلَ الظُّهْرِ، وَأَرْبَعٍ بَعْدَهَا، حَرَّمَهُ اللَّهُ عَلَى النَّارِ».',
    source: 'رواه الترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.dhuhr,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e32',
    text: '«إِنَّهَا سَاعَةٌ تُفْتَحُ فِيهَا أَبْوَابُ السَّمَاءِ، وَأُحِبُّ أَنْ يَصْعَدَ لِي فِيهَا عَمَلٌ صَالِحٌ».',
    source: 'رواه الترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.dhuhr,
    note: 'كان ﷺ يصلي أربعًا بعد زوال الشمس قبل الظهر.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e33',
    text: '«رَحِمَ اللَّهُ امْرَأً صَلَّى قَبْلَ الْعَصْرِ أَرْبَعًا».',
    source: 'رواه أبو داود والترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.asr,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e34',
    text: '«لَا تَزَالُ أُمَّتِي بِخَيْرٍ، أَوْ قَالَ: عَلَى الْفِطْرَةِ، مَا لَمْ يُؤَخِّرُوا الْمَغْرِبَ إِلَى أَنْ تَشْتَبِكَ النُّجُومُ».',
    source: 'رواه أبو داود',
    tone: HadithTone.encouragement,
    category: HadithCategory.maghrib,
  ),
  PrayerHadith(
    id: 'e35',
    text: '«صَلُّوا قَبْلَ صَلَاةِ الْمَغْرِبِ»، قال في الثالثة: «لِمَنْ شَاءَ، كَرَاهِيَةَ أَنْ يَتَّخِذَهَا النَّاسُ سُنَّةً».',
    source: 'رواه البخاري',
    tone: HadithTone.encouragement,
    category: HadithCategory.maghrib,
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e36',
    text: '«مَنْ صَلَّى الْعِشَاءَ فِي جَمَاعَةٍ فَكَأَنَّمَا قَامَ نِصْفَ اللَّيْلِ، وَمَنْ صَلَّى الصُّبْحَ فِي جَمَاعَةٍ فَكَأَنَّمَا صَلَّى اللَّيْلَ كُلَّهُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.isha,
  ),
  PrayerHadith(
    id: 'e37',
    text: '«قَدْ صَلَّى النَّاسُ وَنَامُوا، أَمَا إِنَّكُمْ فِي صَلَاةٍ مَا انْتَظَرْتُمُوهَا».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.isha,
    note: 'أخّر النبي ﷺ العشاء ليلة إلى شطر الليل ثم صلى وقال ذلك.',
  ),
  PrayerHadith(
    id: 'e38',
    text: '«فِيهِ سَاعَةٌ لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ، وَهُوَ قَائِمٌ يُصَلِّي، يَسْأَلُ اللَّهَ تَعَالَى شَيْئًا، إِلَّا أَعْطَاهُ إِيَّاهُ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.jumuah,
    note: 'ذكر النبي ﷺ يوم الجمعة وقال ذلك.',
  ),
  PrayerHadith(
    id: 'e39',
    text: '«مَنِ اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ، ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِنْ خُطْبَتِهِ، ثُمَّ يُصَلِّي مَعَهُ، غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ الْأُخْرَى، وَفَضْلُ ثَلَاثَةِ أَيَّامٍ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.jumuah,
  ),
  PrayerHadith(
    id: 'e40',
    text: '«خَيْرُ يَوْمٍ طَلَعَتْ عَلَيْهِ الشَّمْسُ يَوْمُ الْجُمُعَةِ، فِيهِ خُلِقَ آدَمُ، وَفِيهِ أُدْخِلَ الْجَنَّةَ، وَفِيهِ أُخْرِجَ مِنْهَا».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.jumuah,
  ),
  PrayerHadith(
    id: 'e41',
    text: '«مَنْ نَسِيَ صَلَاةً فَلْيُصَلِّهَا إِذَا ذَكَرَهَا، لَا كَفَّارَةَ لَهَا إِلَّا ذَلِكَ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.qada,
  ),
];

const warningHadiths = <PrayerHadith>[
  PrayerHadith(
    id: 'w1',
    text: '«بَيْنَ الرَّجُلِ وَبَيْنَ الشِّرْكِ وَالْكُفْرِ تَرْكُ الصَّلَاةِ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w2',
    text: '«خَمْسُ صَلَوَاتٍ افْتَرَضَهُنَّ اللَّهُ تَعَالَى، مَنْ أَحْسَنَ وُضُوءَهُنَّ وَصَلَّاهُنَّ لِوَقْتِهِنَّ وَأَتَمَّ رُكُوعَهُنَّ وَخُشُوعَهُنَّ كَانَ لَهُ عَلَى اللَّهِ عَهْدٌ أَنْ يَغْفِرَ لَهُ، وَمَنْ لَمْ يَفْعَلْ فَلَيْسَ لَهُ عَلَى اللَّهِ عَهْدٌ، إِنْ شَاءَ غَفَرَ لَهُ وَإِنْ شَاءَ عَذَّبَهُ»',
    source: 'رواه أبو داود والنسائي وابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w3',
    text: '«إِنَّ أَوَّلَ مَا يُحَاسَبُ بِهِ الْعَبْدُ يَوْمَ الْقِيَامَةِ مِنْ عَمَلِهِ صَلَاتُهُ، فَإِنْ صَلَحَتْ فَقَدْ أَفْلَحَ وَأَنْجَحَ، وَإِنْ فَسَدَتْ فَقَدْ خَابَ وَخَسِرَ، فَإِنِ انْتَقَصَ مِنْ فَرِيضَتِهِ شَيْءٌ قَالَ الرَّبُّ عَزَّ وَجَلَّ: انْظُرُوا هَلْ لِعَبْدِي مِنْ تَطَوُّعٍ فَيُكْمِلُ بِهَا مَا انْتَقَصَ مِنَ الْفَرِيضَةِ، ثُمَّ يَكُونُ سَائِرُ عَمَلِهِ عَلَى ذَلِكَ»',
    source: 'رواه الترمذي وأبو داود والنسائي',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w4',
    text: '«مَنْ سَمِعَ النِّدَاءَ فَلَمْ يَأْتِهِ فَلَا صَلَاةَ لَهُ إِلَّا مِنْ عُذْرٍ»',
    source: 'رواه ابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.jamaah,
  ),
  PrayerHadith(
    id: 'w5',
    text: '«أَثْقَلُ الصَّلَاةِ عَلَى الْمُنَافِقِينَ صَلَاةُ الْعِشَاءِ وَصَلَاةُ الْفَجْرِ، وَلَوْ يَعْلَمُونَ مَا فِيهِمَا لَأَتَوْهُمَا وَلَوْ حَبْوًا، وَلَقَدْ هَمَمْتُ أَنْ آمُرَ بِالصَّلَاةِ فَتُقَامَ، ثُمَّ آمُرَ رَجُلًا فَيُصَلِّيَ بِالنَّاسِ، ثُمَّ أَنْطَلِقَ مَعِي بِرِجَالٍ مَعَهُمْ حُزَمٌ مِنْ حَطَبٍ إِلَى قَوْمٍ لَا يَشْهَدُونَ الصَّلَاةَ فَأُحَرِّقَ عَلَيْهِمْ بُيُوتَهُمْ بِالنَّارِ»',
    source: 'متفق عليه',
    tone: HadithTone.warning,
    category: HadithCategory.isha,
    note: 'يصلح للعشاء والفجر.',
  ),
  PrayerHadith(
    id: 'w6',
    text: '«مَنْ تَرَكَ صَلَاةَ الْعَصْرِ فَقَدْ حَبِطَ عَمَلُهُ»',
    source: 'رواه البخاري',
    tone: HadithTone.warning,
    category: HadithCategory.asr,
  ),
  PrayerHadith(
    id: 'w7',
    text: '«تِلْكَ صَلَاةُ الْمُنَافِقِ، يَجْلِسُ يَرْقُبُ الشَّمْسَ حَتَّى إِذَا كَانَتْ بَيْنَ قَرْنَيْ شَيْطَانٍ قَامَ فَنَقَرَهَا أَرْبَعًا، لَا يَذْكُرُ اللَّهَ فِيهَا إِلَّا قَلِيلًا»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.asr,
    note: 'في تأخير العصر إلى آخر وقتها.',
  ),
  PrayerHadith(
    id: 'w8',
    text: '«مَنْ صَلَّى الصُّبْحَ فَهُوَ فِي ذِمَّةِ اللَّهِ، فَلَا يَطْلُبَنَّكُمُ اللَّهُ مِنْ ذِمَّتِهِ بِشَيْءٍ، فَإِنَّهُ مَنْ يَطْلُبْهُ مِنْ ذِمَّتِهِ بِشَيْءٍ يُدْرِكْهُ، ثُمَّ يَكُبَّهُ عَلَى وَجْهِهِ فِي نَارِ جَهَنَّمَ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.fajr,
  ),
  PrayerHadith(
    id: 'w9',
    text: '«مَنْ تَرَكَ ثَلَاثَ جُمَعٍ تَهَاوُنًا بِهَا طَبَعَ اللَّهُ عَلَى قَلْبِهِ»',
    source: 'رواه أبو داود والترمذي والنسائي وابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.jumuah,
  ),
  PrayerHadith(
    id: 'w10',
    text: '«لَيَنْتَهِيَنَّ أَقْوَامٌ عَنْ وَدْعِهِمُ الْجُمُعَاتِ، أَوْ لَيَخْتِمَنَّ اللَّهُ عَلَى قُلُوبِهِمْ، ثُمَّ لَيَكُونُنَّ مِنَ الْغَافِلِينَ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.jumuah,
  ),
  PrayerHadith(
    id: 'w11',
    text: '«لَا يَزَالُ قَوْمٌ يَتَأَخَّرُونَ حَتَّى يُؤَخِّرَهُمُ اللَّهُ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.mosque,
    note: 'في التأخر عن الصفوف الأولى.',
  ),
  PrayerHadith(
    id: 'w12',
    text: '«أَسْبِغُوا الْوُضُوءَ، وَيْلٌ لِلْأَعْقَابِ مِنَ النَّارِ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w13',
    text: '«لَا تُجْزِئُ صَلَاةٌ لَا يُقِيمُ الرَّجُلُ فِيهَا صُلْبَهُ فِي الرُّكُوعِ وَالسُّجُودِ»',
    source: 'رواه أبو داود والترمذي والنسائي وابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w14',
    text: '«إِنَّ الرَّجُلَ لَيَنْصَرِفُ وَمَا كُتِبَ لَهُ إِلَّا عُشْرُ صَلَاتِهِ، تُسْعُهَا، ثُمُنُهَا، سُبْعُهَا، سُدُسُهَا، خُمُسُهَا، رُبُعُهَا، ثُلُثُهَا، نِصْفُهَا»',
    source: 'رواه أبو داود',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w15',
    text: '«إِيَّاكُمْ وَالِالْتِفَاتَ فِي الصَّلَاةِ، فَإِنَّ الِالْتِفَاتَ فِي الصَّلَاةِ هَلَكَةٌ، فَإِنْ كَانَ لَا بُدَّ فَفِي التَّطَوُّعِ لَا فِي الْفَرِيضَةِ»',
    source: 'رواه الترمذي',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
];

const allPrayerHadiths = [...encouragementHadiths, ...warningHadiths];

PrayerHadith? hadithById(String id) {
  for (final h in allPrayerHadiths) {
    if (h.id == id) return h;
  }
  return null;
}
