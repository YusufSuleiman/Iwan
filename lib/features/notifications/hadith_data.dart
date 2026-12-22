// بيانات أحاديث تنبيهات الصلاة بعد المراجعة الشرعية:
// ترغيب (٤١) وترهيب (١٢)، مجموعها ٥٣.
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
    this.jamaahContext = false,
    this.severeWarning = false,
    this.propheticSaying = true,
    this.contextGated = false,
    this.firstHadithOnly = false,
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

  /// حديث مسجد/جماعة ولو كان تصنيفه الأساسي صلاة بعينها؛
  /// يخضع لإعداد المستخدم ولسقف مرة يوميًا.
  final bool jamaahContext;

  /// كفر/حبط/نفاق: لا يظهر بعد فوات وقت الصلاة.
  final bool severeWarning;

  /// false لرواية فعل لا قول، حتى لا تُنسب بصيغة «قال ﷺ».
  final bool propheticSaying;

  /// مقيد بسياق لا يعرفه التطبيق (كوجوب الجمعة على
  /// المستخدم): يخضع لإعداد أحاديث المسجد والجماعة، فمن
  /// أغلقه لا يصله، كالنساء والمعذورين.
  final bool contextGated;

  /// لا يظهر إلا في أول تنبيه حديث للصلاة (+٥ دقائق)،
  /// أقرب خانة ممكنة قبل وقتها إذ لا خانة قبل الأذان بعد.
  final bool firstHadithOnly;

  bool get mosqueOrJamaah =>
      jamaahContext ||
      category == HadithCategory.mosque ||
      category == HadithCategory.jamaah;

  /// هل يصلح لصلاة بعينها في يوم بعينه؟
  bool appliesTo(PrayerId prayer, DateTime date) {
    // بشّروا المشائين في الظلم: الفجر والعشاء.
    if (id == 'e24') {
      return prayer == PrayerId.fajr || prayer == PrayerId.isha;
    }
    // اجتماع الملائكة: الفجر ولو كان سياقه جماعة.
    if (id == 'e26') return prayer == PrayerId.fajr;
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
      '${propheticSaying ? 'قال ﷺ: ' : ''}$text ($source)'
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
    source: 'متفق عليه واللفظ لمسلم',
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
    source: 'رواه ابن ماجه، وصحح بمجموع طرقه',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'e8',
    text: '«قُمْ يَا بِلَالُ، فَأَرِحْنَا بِالصَّلَاةِ».',
    source: 'رواه أبو داود',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
    note: 'الصلاة راحة لا عبء.',
  ),
  PrayerHadith(
    id: 'e9',
    text: '«مَا مِنْ مُسْلِمٍ يَتَوَضَّأُ فَيُحْسِنُ وُضُوءَهُ ثُمَّ يَقُومُ فَيُصَلِّي رَكْعَتَيْنِ مُقْبِلٌ عَلَيْهِمَا بِقَلْبِهِ وَوَجْهِهِ إِلَّا وَجَبَتْ لَهُ الْجَنَّةُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
    note: 'سنة الوضوء.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e10',
    text: '«مَا مِنْ عَبْدٍ مُسْلِمٍ يُصَلِّي لِلَّهِ كُلَّ يَوْمٍ ثِنْتَيْ عَشْرَةَ رَكْعَةً تَطَوُّعًا غَيْرَ فَرِيضَةٍ إِلَّا بَنَى اللَّهُ لَهُ بَيْتًا فِي الْجَنَّةِ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.general,
    note:
        'توزيعها عند الترمذي: أربع قبل الظهر، وركعتان بعدها، '
        'وركعتان بعد المغرب، وركعتان بعد العشاء، وركعتان قبل الفجر.',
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
    source: 'رواه أبو داود والترمذي وقال حسن، وصحح لغيره',
    tone: HadithTone.encouragement,
    category: HadithCategory.adhan,
  ),
  PrayerHadith(
    id: 'e14',
    text: '«مَنْ قَالَ مِثْلَ هَذَا يَقِينًا دَخَلَ الْجَنَّةَ».',
    source: 'رواه النسائي، وهو حسن',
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
    text: '«مَنْ قَالَ حِينَ يَسْمَعُ الْمُؤَذِّنَ: أَشْهَدُ أَنْ لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، وَأَنَّ مُحَمَّدًا عَبْدُهُ وَرَسُولُهُ، رَضِيتُ بِاللَّهِ رَبًّا، وَبِمُحَمَّدٍ رَسُولًا، وَبِالْإِسْلَامِ دِينًا، غُفِرَ لَهُ ذَنْبُهُ».',
    source: 'رواه مسلم',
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
    source: 'رواه أبو داود والترمذي، وحسن أو صحيح لغيره بمجموع طرقه',
    tone: HadithTone.encouragement,
    category: HadithCategory.jamaah,
    jamaahContext: true,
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
    jamaahContext: true,
  ),
  PrayerHadith(
    id: 'e27',
    text: 'كَانَ النَّبِيُّ ﷺ إِذَا صَلَّى الْفَجْرَ جَلَسَ فِي مُصَلَّاهُ حَتَّى تَطْلُعَ الشَّمْسُ حَسَنًا.',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajr,
    propheticSaying: false,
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
    text: '«يَتَعَاقَبُونَ فِيكُمْ مَلَائِكَةٌ بِاللَّيْلِ وَمَلَائِكَةٌ بِالنَّهَارِ، وَيَجْتَمِعُونَ فِي صَلَاةِ الْفَجْرِ وَصَلَاةِ الْعَصْرِ، ثُمَّ يَعْرُجُ الَّذِينَ بَاتُوا فِيكُمْ، فَيَسْأَلُهُمْ رَبُّهُمْ وَهُوَ أَعْلَمُ بِهِمْ: كَيْفَ تَرَكْتُمْ عِبَادِي؟ فَيَقُولُونَ: تَرَكْنَاهُمْ وَهُمْ يُصَلُّونَ، وَأَتَيْنَاهُمْ وَهُمْ يُصَلُّونَ».',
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
    note: 'سنة قبل الظهر؛ كان ﷺ يصلي أربعًا بعد زوال الشمس، ولا يُجزم أنها زائدة على الراتبة.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e33',
    text: '«رَحِمَ اللَّهُ امْرَأً صَلَّى قَبْلَ الْعَصْرِ أَرْبَعًا».',
    source: 'رواه أبو داود والترمذي',
    tone: HadithTone.encouragement,
    category: HadithCategory.asr,
    note: 'سنة غير راتبة مؤكدة.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e34',
    text: 'كَانَ النَّبِيُّ ﷺ يُصَلِّي الْمَغْرِبَ إِذَا غَرَبَتِ الشَّمْسُ وَتَوَارَتْ بِالْحِجَابِ.',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.maghrib,
    note: 'في تعجيل المغرب عند غروب الشمس.',
    propheticSaying: false,
  ),
  PrayerHadith(
    id: 'e35',
    text: '«صَلُّوا قَبْلَ صَلَاةِ الْمَغْرِبِ»، قال في الثالثة: «لِمَنْ شَاءَ، كَرَاهِيَةَ أَنْ يَتَّخِذَهَا النَّاسُ سُنَّةً».',
    source: 'رواه البخاري',
    tone: HadithTone.encouragement,
    category: HadithCategory.maghrib,
    note: 'سنة لمن شاء، واستحبابها مختلف فيه فقهيًا.',
    sunnah: true,
  ),
  PrayerHadith(
    id: 'e36',
    text: '«مَنْ صَلَّى الْعِشَاءَ فِي جَمَاعَةٍ فَكَأَنَّمَا قَامَ نِصْفَ اللَّيْلِ، وَمَنْ صَلَّى الصُّبْحَ فِي جَمَاعَةٍ فَكَأَنَّمَا صَلَّى اللَّيْلَ كُلَّهُ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.isha,
    jamaahContext: true,
  ),
  PrayerHadith(
    id: 'e37',
    text: '«قَدْ صَلَّى النَّاسُ وَنَامُوا، أَمَا إِنَّكُمْ فِي صَلَاةٍ مَا انْتَظَرْتُمُوهَا».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.isha,
    note: 'أخّر النبي ﷺ العشاء ليلة إلى شطر الليل ثم صلى وقال ذلك؛ ولا يُفهم منه طلب تأخيرها دائمًا.',
  ),
  PrayerHadith(
    id: 'e38',
    text: '«فِيهِ سَاعَةٌ لَا يُوَافِقُهَا عَبْدٌ مُسْلِمٌ، وَهُوَ قَائِمٌ يُصَلِّي، يَسْأَلُ اللَّهَ تَعَالَى شَيْئًا، إِلَّا أَعْطَاهُ إِيَّاهُ».',
    source: 'متفق عليه',
    tone: HadithTone.encouragement,
    category: HadithCategory.jumuah,
    note: 'ذكر النبي ﷺ يوم الجمعة وقال ذلك، دون تعيين لهذه الساعة.',
  ),
  PrayerHadith(
    id: 'e39',
    text: '«مَنِ اغْتَسَلَ ثُمَّ أَتَى الْجُمُعَةَ فَصَلَّى مَا قُدِّرَ لَهُ، ثُمَّ أَنْصَتَ حَتَّى يَفْرُغَ مِنْ خُطْبَتِهِ، ثُمَّ يُصَلِّي مَعَهُ، غُفِرَ لَهُ مَا بَيْنَهُ وَبَيْنَ الْجُمُعَةِ الْأُخْرَى، وَفَضْلُ ثَلَاثَةِ أَيَّامٍ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.jumuah,
    note: 'والغسل لا يُقدَّم فرضًا متفقًا عليه.',
    firstHadithOnly: true,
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
    note: 'للقضاء المستقل في النسيان والنوم، لا تعميمًا على متعمد الترك.',
  ),
  PrayerHadith(
    id: 'e42',
    text: '«مَنْ صَلَّى صَلَاةَ الصُّبْحِ فَهُوَ فِي ذِمَّةِ اللَّهِ، فَلَا يَطْلُبَنَّكُمُ اللَّهُ مِنْ ذِمَّتِهِ بِشَيْءٍ، فَإِنَّهُ مَنْ يَطْلُبْهُ مِنْ ذِمَّتِهِ بِشَيْءٍ يُدْرِكْهُ، ثُمَّ يَكُبَّهُ عَلَى وَجْهِهِ فِي نَارِ جَهَنَّمَ».',
    source: 'رواه مسلم',
    tone: HadithTone.encouragement,
    category: HadithCategory.fajr,
  ),
];

const warningHadiths = <PrayerHadith>[
  PrayerHadith(
    id: 'w1',
    text: '«إِنَّ بَيْنَ الرَّجُلِ وَبَيْنَ الشِّرْكِ وَالْكُفْرِ تَرْكَ الصَّلَاةِ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.general,
    note: 'جاحد وجوبها كافر بالإجماع، وتاركها كسلًا مختلف فيه والجمهور على عدم تكفيره.',
    severeWarning: true,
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
    id: 'w6',
    text: '«مَنْ تَرَكَ صَلَاةَ الْعَصْرِ فَقَدْ حَبِطَ عَمَلُهُ»',
    source: 'رواه البخاري',
    tone: HadithTone.warning,
    category: HadithCategory.asr,
    severeWarning: true,
  ),
  PrayerHadith(
    id: 'w7',
    text: '«تِلْكَ صَلَاةُ الْمُنَافِقِ، يَجْلِسُ يَرْقُبُ الشَّمْسَ حَتَّى إِذَا كَانَتْ بَيْنَ قَرْنَيْ شَيْطَانٍ قَامَ فَنَقَرَهَا أَرْبَعًا، لَا يَذْكُرُ اللَّهَ فِيهَا إِلَّا قَلِيلًا»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.asr,
    note: 'في تأخير العصر ونقرها آخر وقتها.',
    severeWarning: true,
  ),
  PrayerHadith(
    id: 'w9',
    text: '«مَنْ تَرَكَ ثَلَاثَ جُمَعٍ تَهَاوُنًا بِهَا طَبَعَ اللَّهُ عَلَى قَلْبِهِ»',
    source: 'رواه أبو داود والترمذي والنسائي وابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.jumuah,
    contextGated: true,
  ),
  PrayerHadith(
    id: 'w10',
    text: '«لَيَنْتَهِيَنَّ أَقْوَامٌ عَنْ وَدْعِهِمُ الْجُمُعَاتِ، أَوْ لَيَخْتِمَنَّ اللَّهُ عَلَى قُلُوبِهِمْ، ثُمَّ لَيَكُونُنَّ مِنَ الْغَافِلِينَ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.jumuah,
    contextGated: true,
  ),
  PrayerHadith(
    id: 'w11',
    text: '«تَقَدَّمُوا فَائْتَمُّوا بِي، وَلْيَأْتَمَّ بِكُمْ مَنْ بَعْدَكُمْ، لَا يَزَالُ قَوْمٌ يَتَأَخَّرُونَ حَتَّى يُؤَخِّرَهُمُ اللَّهُ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.mosque,
    note: 'لمن في المسجد، في التأخر عن الصفوف الأولى.',
  ),
  PrayerHadith(
    id: 'w12',
    text: '«وَيْلٌ لِلْأَعْقَابِ مِنَ النَّارِ»',
    source: 'رواه مسلم',
    tone: HadithTone.warning,
    category: HadithCategory.general,
    note: 'قال أبو هريرة رضي الله عنه: أسبغوا الوضوء.',
  ),
  PrayerHadith(
    id: 'w13',
    text: '«لَا تُجْزِئُ صَلَاةٌ لَا يُقِيمُ فِيهَا الرَّجُلُ ـ يَعْنِي ـ صُلْبَهُ فِي الرُّكُوعِ وَالسُّجُودِ»',
    source: 'رواه أبو داود والترمذي والنسائي وابن ماجه',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w14',
    text: '«إِنَّ الرَّجُلَ لَيَنْصَرِفُ وَمَا كُتِبَ لَهُ إِلَّا عُشْرُ صَلَاتِهِ، تُسْعُهَا، ثُمُنُهَا، سُبْعُهَا، سُدُسُهَا، خُمُسُهَا، رُبُعُهَا، ثُلُثُهَا، نِصْفُهَا»',
    source: 'رواه أبو داود، وهو حسن وصحح بمجموع طرقه',
    tone: HadithTone.warning,
    category: HadithCategory.general,
  ),
  PrayerHadith(
    id: 'w15',
    text: '«هُوَ اخْتِلَاسٌ يَخْتَلِسُهُ الشَّيْطَانُ مِنْ صَلَاةِ الْعَبْدِ»',
    source: 'رواه البخاري',
    tone: HadithTone.warning,
    category: HadithCategory.general,
    note: 'سُئل النبي ﷺ عن الالتفات في الصلاة فقال ذلك.',
  ),
];

const allPrayerHadiths = [...encouragementHadiths, ...warningHadiths];

PrayerHadith? hadithById(String id) {
  for (final h in allPrayerHadiths) {
    if (h.id == id) return h;
  }
  return null;
}
