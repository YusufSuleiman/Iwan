// النسخ الاحتياطي لبيانات إيوان: ملف JSON واحد فيه كل بيانات
// المستخدم (سجلات الصلاة، سجل حركات القضاء، تسجيلات العبادات،
// والإعدادات) لينقله بين الهواتف أو يحفظه خارج التطبيق.
//
// الصيغة مُصدَّرة برقم إصدار، والتحقق عند الاستيراد صارم وكامل
// قبل لمس أي بيانات حالية: ملف تالف أو من إصدار أحدث يُرفض
// برسالة عربية واضحة ولا يضيع شيء. التحقق دلالي أيضًا لا
// حدودي فقط: قيم متناقضة داخل الحدود (محتوى بعد لحظة
// التصدير، مفتاح مصدر لا يطابق أصله، فترة لا تطابق يومها)
// تُرفض، بهامش يومين لاختلاف المنطقة الزمنية والساعة حتى
// لا تُرفض نسخة شرعية قديمة. الأوقات لحظات epoch
// بالمللي ثانية (لا تتأثر بالمنطقة الزمنية)، ومفاتيح الأيام
// تبقى كما سُجّلت محليًا.
//
// التصدير اختياريًا مشفّر بكلمة مرور (انظر backup_crypto.dart)؛
// النسخة العادية نصية وفيها إحداثيات الموقع إن وُجدت، فالواجهة
// تنبّه المستخدم لحفظها في مكان خاص.
import 'dart:convert';

import '../prayer_times/prayer_models.dart';
import '../qada/qada_models.dart';
import '../records/prayer_record.dart';
import '../sunnah/sunnah_models.dart';
import '../worship/wird_models.dart';
import '../worship/worship_models.dart';

/// إصدار صيغة النسخة الحالي. يُزاد عند أي تغيير غير متوافق،
/// ويُرفض استيراد ما هو أحدث منه بدل تخمين معناه.
const backupFormatVersion = 1;

/// علامة صيغة ملف النسخة (العادية والمشفرة على حد سواء).
const backupFormatMarker = 'iwan-backup';

/// حد أقصى لحجم ملف الاستيراد بالبايتات (بيانات سنوات طويلة
/// أصغر بكثير). يوافقه حدّ منتقي الملفات الأصلي في أندرويد،
/// ويُفرض عند التصدير أيضًا حتى لا تُحفظ نسخة لا تُستورد.
const maxBackupBytes = 20 * 1024 * 1024;

/// حجم محتوى نسخة بالبايتات كما سيُحفظ في الملف (UTF-8)،
/// لا بعدد الحروف: الحرف العربي بايتان.
int backupContentBytes(String content) => utf8.encode(content).length;

/// يرفض محتوى نسخة يتجاوز حد الاستيراد قبل حفظه، حتى لا
/// يكتشف المستخدم عند الاستيراد أن نسخته لا تُفتح.
void ensureBackupWithinImportLimit(
  String content, {
  int limit = maxBackupBytes,
  String? message,
}) {
  if (backupContentBytes(content) > limit) {
    throw BackupException(
      message ??
          'حجم بياناتك يتجاوز أكبر حجم يقبله الاستيراد، '
              'فلم نحفظ نسخة لا يمكن استيرادها لاحقًا.',
    );
  }
}

/// هل يتجاوز محتوى وارد حد الاستيراد بالبايتات؟ عدّ الحروف
/// أولًا رفض سريع: بايتات UTF-8 لا تقل عن عدد وحدات UTF-16.
bool _exceedsImportLimit(String raw) =>
    raw.length > maxBackupBytes || backupContentBytes(raw) > maxBackupBytes;

// حدود معقولة لقيم ملف وارد: التطبيق نفسه لا ينتج ما يجاوزها،
// فما جاوزها ملف معبث به يُرفض بدل استيراد أرقام مستحيلة.
const _maxMovementId = 100000000;
const _maxMovementDelta = 100000;
const _maxNoteLength = 1000;
const _maxPlaceNameLength = 200;

/// يجرد علامة BOM إن صدّرتها أداة تحرير قبل JSON، فلا يُرفض
/// ملف سليم لمجرد محرّر نصوص أعاد حفظه.
String stripBackupBom(String raw) =>
    raw.startsWith('\uFEFF') ? raw.substring(1) : raw;

class BackupException implements Exception {
  const BackupException(this.message);

  /// رسالة عربية جاهزة للعرض على المستخدم.
  final String message;

  @override
  String toString() => message;
}

/// نسخة احتياطية كاملة مُتحقق منها.
class IwanBackup {
  const IwanBackup({
    required this.exportedAt,
    required this.settings,
    required this.records,
    required this.qadaMovements,
    required this.worshipCheckIns,
    this.wirdState = const WirdState(),
    this.wirdEntries = const [],
    this.sunnahCheckIns = const [],
  });

  final DateTime exportedAt;
  final AppSettings settings;
  final List<PrayerRecord> records;
  final List<QadaMovement> qadaMovements;
  final List<WorshipCheckIn> worshipCheckIns;

  /// ورد القرآن: الموضع/الختمات وسجل الأيام. غائب في النسخ
  /// الأقدم فيرجع لبداية ختمة بلا سجل.
  final WirdState wirdState;
  final List<WirdDayEntry> wirdEntries;

  /// تسجيلات السنن اليومية. غائبة في النسخ الأقدم فترجع فارغة،
  /// وإعداد تفعيلها غائب هناك أيضًا فيرجع مغلقًا افتراضيًا.
  final List<SunnahCheckIn> sunnahCheckIns;

  String encode() {
    final json = {
      'format': backupFormatMarker,
      'version': backupFormatVersion,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'settings': settings.toJson(),
      'prayerRecords': [
        for (final r in records)
          {
            'dateKey': r.dateKey,
            'prayer': r.prayer.name,
            'prayed': r.prayed,
            'scheduledAtMs': r.scheduledAt.millisecondsSinceEpoch,
            'prayedAtMs': r.prayedAt?.millisecondsSinceEpoch,
            'mosque': r.mosque,
          },
      ],
      'qadaMovements': [
        for (final m in qadaMovements)
          {
            'id': m.id,
            'type': m.type.name,
            'prayer': m.prayer.name,
            'delta': m.delta,
            'createdAtMs': m.createdAt.millisecondsSinceEpoch,
            'note': m.note,
            'originDateKey': m.originDateKey,
            'sourceKey': m.sourceKey,
          },
      ],
      'wird': {
        'nextPage': wirdState.nextPage,
        'completedKhatmas': wirdState.completedKhatmas,
        'khatmaStartedAtMs': wirdState.khatmaStartedAt?.millisecondsSinceEpoch,
        'entries': [
          for (final e in wirdEntries)
            {
              'dateKey': e.dateKey,
              'pages': e.pages,
              'recordedAtMs': e.recordedAt.millisecondsSinceEpoch,
            },
        ],
      },
      'sunnahCheckIns': [
        for (final c in sunnahCheckIns)
          {
            'dateKey': c.dateKey,
            'item': c.item.name,
            'done': c.done,
            'recordedAtMs': c.recordedAt.millisecondsSinceEpoch,
          },
      ],
      'worshipCheckIns': [
        for (final c in worshipCheckIns)
          {
            'type': c.type.name,
            'periodKey': c.periodKey,
            'dateKey': c.dateKey,
            'done': c.done,
            'recordedAtMs': c.recordedAt.millisecondsSinceEpoch,
          },
      ],
    };
    return const JsonEncoder.withIndent('  ').convert(json);
  }

  /// يفكّ ملف نسخة ويتحقق منه بالكامل؛ يرمي [BackupException]
  /// برسالة عربية عند أي خلل، دون أي أثر جانبي.
  static IwanBackup decode(String rawInput) {
    final raw = stripBackupBom(rawInput);
    if (_exceedsImportLimit(raw)) {
      throw const BackupException('ملف النسخة كبير جدًا، فلم نستورده.');
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw const BackupException(
        'هذا الملف ليس نسخة احتياطية صالحة من إيوان.',
      );
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != backupFormatMarker) {
      throw const BackupException(
        'هذا الملف ليس نسخة احتياطية صالحة من إيوان.',
      );
    }
    if (decoded['encrypted'] == true) {
      throw const BackupException(
        'هذه النسخة محمية بكلمة مرور؛ استوردها من داخل التطبيق '
        'وأدخل كلمة المرور.',
      );
    }
    final version = decoded['version'];
    if (version is! int || version < 1) {
      throw const BackupException('ملف النسخة تالف، فلم نستورده.');
    }
    if (version > backupFormatVersion) {
      throw const BackupException(
        'هذه النسخة من إصدار أحدث من إيوان؛ حدّث التطبيق أولًا '
        'ثم استوردها.',
      );
    }
    try {
      return _decodeV1(decoded);
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('ملف النسخة تالف، فلم نستورده.');
    }
  }

  static IwanBackup _decodeV1(Map<String, dynamic> json) {
    final exportedAt = DateTime.tryParse(json['exportedAt'] as String? ?? '');
    if (exportedAt == null) throw const _Corrupt();
    // تاريخ التصدير مرساة الاتساق الدلالي كله: محتوى النسخة
    // لا يمكن أن يسبق وجود التطبيق ولا أن يأتي بعد لحظة
    // تصديره. هامش يومين يغطي اختلاف المنطقة الزمنية بين
    // هاتف التصدير وهاتف الاستيراد وانحراف ساعة بسيطًا،
    // وما جاوزه ملف معبث به أو ساعة هاتف خاطئة خطأً فادحًا.
    if (exportedAt.year < 2000 || exportedAt.year > 2100) {
      throw const _Corrupt();
    }
    if (exportedAt.isAfter(DateTime.now().add(_clockSlack))) {
      throw const BackupException(
        'تاريخ إنشاء النسخة في المستقبل؛ تحقق من تاريخ هذا '
        'الهاتف ثم حاول مرة أخرى.',
      );
    }

    final rawSettings = json['settings'];
    if (rawSettings is! Map<String, dynamic>) throw const _Corrupt();
    // أسماء أماكن بطول معقول؛ fromJson يقصّ تعديلات الدقائق
    // إلى ±١٢٠ فلا تدخل النسخة بقيم مستحيلة.
    for (final placeKey in const ['city', 'country']) {
      final place = rawSettings[placeKey];
      if (place != null &&
          (place is! String || place.length > _maxPlaceNameLength)) {
        throw const _Corrupt();
      }
    }
    final settings = AppSettings.fromJson(rawSettings);
    // كل زوج إحداثيات (القديم المشترك وGPS والمدينة) زوج
    // واحد دائمًا، فنصف زوج أو قيمة خارج المدى ملف معبث به.
    for (final (lat, lng) in [
      (settings.latitude, settings.longitude),
      (settings.gpsLatitude, settings.gpsLongitude),
      (settings.cityLatitude, settings.cityLongitude),
    ]) {
      if ((lat == null) != (lng == null) ||
          (lat != null && (!lat.isFinite || lat < -90 || lat > 90)) ||
          (lng != null && (!lng.isFinite || lng < -180 || lng > 180))) {
        throw const _Corrupt();
      }
    }

    final records = <PrayerRecord>[];
    final seenRecords = <String>{};
    for (final entry in _list(json, 'prayerRecords')) {
      final dateKey = _dateKey(entry['dateKey']);
      final prayer = _obligatoryPrayer(entry['prayer']);
      if (!seenRecords.add('$dateKey/${prayer.name}')) throw const _Corrupt();
      final prayed = _bool(entry['prayed']);
      final scheduledAt = _moment(entry['scheduledAtMs']);
      final prayedAt = entry['prayedAtMs'] == null
          ? null
          : _moment(entry['prayedAtMs']);
      final mosque = _bool(entry['mosque']);
      // اتساق السجل مع يومه ومع لحظة التصدير كما ينتجه
      // التطبيق: لا تسجيل ليوم قادم، ووقت الأذان حول يوم
      // السجل (عشاء بعد منتصف الليل في خطوط عرض عالية،
      // واختلاف منطقة زمنية)، ووقت الأداء لحظة تسجيل قد
      // تتأخر أيامًا (لمس إشعار باقٍ في الدرج، أو تحرير يوم
      // سابق)، وغير المؤدّاة لا وقت أداء لها ولا مسجد.
      // عشاء الليلة المجدولة بعد لحظة تصدير صباحية مشروعة
      // ضمن الهامش.
      _requireDateKeyNotAfterExport(dateKey, exportedAt);
      _requireMomentNearDateKey(scheduledAt, dateKey);
      _requireNotAfterExport(scheduledAt, exportedAt);
      if (!prayed && (prayedAt != null || mosque)) throw const _Corrupt();
      if (prayedAt != null) {
        _requireRegistrationMoment(prayedAt, dateKey, exportedAt);
      }
      records.add(
        PrayerRecord(
          dateKey: dateKey,
          prayer: prayer,
          prayed: prayed,
          scheduledAt: scheduledAt,
          prayedAt: prayedAt,
          mosque: mosque,
        ),
      );
    }

    final movements = <QadaMovement>[];
    final seenIds = <int>{};
    final seenSourceKeys = <String>{};
    for (final entry in _list(json, 'qadaMovements')) {
      final type = QadaMovementType.values
          .where((t) => t.name == entry['type'])
          .firstOrNull;
      final delta = entry['delta'];
      if (type == null ||
          delta is! int ||
          delta == 0 ||
          delta.abs() > _maxMovementDelta) {
        throw const _Corrupt();
      }
      // اتساق الإشارة مع النوع كما ينتجه التطبيق دائمًا،
      // والقضاء خصم صلاة واحدة في كل مرة لا مقدارًا حرًا.
      if (((type == QadaMovementType.add || type == QadaMovementType.autoAdd) &&
              delta < 0) ||
          (type == QadaMovementType.deduct && delta != -1)) {
        throw const _Corrupt();
      }
      final prayer = _obligatoryPrayer(entry['prayer']);
      final createdAt = _moment(entry['createdAtMs']);
      _requireNotAfterExport(createdAt, exportedAt);
      final id = entry['id'];
      if (id != null &&
          (id is! int || id < 1 || id > _maxMovementId || !seenIds.add(id))) {
        throw const _Corrupt();
      }
      final note = entry['note'];
      if (note != null && (note is! String || note.length > _maxNoteLength)) {
        throw const _Corrupt();
      }
      // تاريخ الصلاة الأصلي ومفتاح المصدر: غائبان في النسخ
      // الأقدم، وحاضران يُتحقق منهما ولا يتكرر مفتاح مصدر.
      final originDateKey = entry['originDateKey'] == null
          ? null
          : _dateKey(entry['originDateKey']);
      final sourceKey = entry['sourceKey'];
      if (sourceKey != null &&
          (sourceKey is! String ||
              sourceKey.isEmpty ||
              sourceKey.length > 120 ||
              !seenSourceKeys.add(sourceKey))) {
        throw const _Corrupt();
      }
      // الأصل ومفتاح المصدر لا يظهران إلا في الإضافة التلقائية
      // وتراجعها، وبصيغة واحدة ينتجها التطبيق: المفتاح مشتق
      // من الأصل والصلاة نفسيهما، فمفتاح لا يطابق حقليه ملف
      // معبث به قد يبعث إضافات لا يمكن التراجع عنها أو يمنع
      // إضافات مشروعة لاحقًا. الإدخال اليدوي المجمل بلا أصل.
      switch (type) {
        case QadaMovementType.add || QadaMovementType.deduct:
          if (originDateKey != null || sourceKey != null) {
            throw const _Corrupt();
          }
        case QadaMovementType.autoAdd:
          if (delta != 1 ||
              originDateKey == null ||
              sourceKey is! String ||
              _autoAddReaddIndex(sourceKey, originDateKey, prayer) == null) {
            throw const _Corrupt();
          }
        case QadaMovementType.adjust:
          // تعديل يدوي بلا أصل ومفتاح، أو تراجع عن إضافة
          // تلقائية بهما معًا وبمقدار سالب واحد؛ نصف الصورة
          // لا ينتجه التطبيق. مرجع التراجع يُفحص بعد جمع
          // الحركات كلها في _validateUndoReferences.
          if ((originDateKey == null) != (sourceKey == null) ||
              (originDateKey != null &&
                  (delta != -1 ||
                      sourceKey is! String ||
                      _undoTargetId(sourceKey, originDateKey, prayer) ==
                          null))) {
            throw const _Corrupt();
          }
      }
      if (originDateKey != null) {
        // الأصل صلاة فاتت قبل إنشاء الحركة أو في يومها؛
        // أصل قديم جدًا مشروع (تسجيل صريح ليوم سابق بعيد)،
        // أما أصل بعد الإنشاء أو بعد التصدير فمتناقض.
        _requireDateKeyNotAfterExport(originDateKey, exportedAt);
        if (_dayGap(createdAt, _dateOfKey(originDateKey)) > _slackDays) {
          throw const _Corrupt();
        }
      }
      movements.add(
        QadaMovement(
          id: id as int?,
          type: type,
          prayer: prayer,
          delta: delta,
          createdAt: createdAt,
          note: note as String?,
          originDateKey: originDateKey,
          sourceKey: sourceKey as String?,
        ),
      );
    }
    _validateMovementReferences(movements);
    // معرفات مختلطة (بعضها null وبعضها رقم) قد تصطدم عند
    // الإدخال: الترقيم التلقائي في SQLite قد يعطي حركة بلا
    // معرف رقمًا تحمله حركة لاحقة فيفشل الاستيراد كله.
    // نرقّم الخالية فوق أكبر معرف موجود، والمعرفات الأصلية
    // تبقى كما هي حتى لا تنكسر روابط التراجع في مفاتيح المصدر.
    if (movements.any((m) => m.id == null)) {
      var nextId = seenIds.fold(0, (max, id) => id > max ? id : max) + 1;
      for (var i = 0; i < movements.length; i++) {
        final movement = movements[i];
        if (movement.id != null) continue;
        movements[i] = QadaMovement(
          id: nextId++,
          type: movement.type,
          prayer: movement.prayer,
          delta: movement.delta,
          createdAt: movement.createdAt,
          note: movement.note,
          originDateKey: movement.originDateKey,
          sourceKey: movement.sourceKey,
        );
      }
    }
    // رصيد سالب لا ينتجه التطبيق؛ وجوده يعني ملفًا معبثًا به.
    final balances = QadaBalances.fromMovements(movements);
    if (PrayerId.obligatory.any((p) => balances[p] < 0)) {
      throw const _Corrupt();
    }

    final checkIns = <WorshipCheckIn>[];
    final seenCheckIns = <String>{};
    for (final entry in _list(json, 'worshipCheckIns')) {
      final type = WorshipType.values
          .where((t) => t.name == entry['type'])
          .firstOrNull;
      final periodKey = entry['periodKey'];
      if (type == null || periodKey is! String) throw const _Corrupt();
      final period = _validatePeriodKey(type, periodKey);
      if (!seenCheckIns.add('${type.name}/$periodKey')) {
        throw const _Corrupt();
      }
      final dateKey = _dateKey(entry['dateKey']);
      final recordedAt = _moment(entry['recordedAtMs']);
      // التسجيل يقع داخل فترته (بهامش منتصف الليل والمنطقة
      // الزمنية)، فلا فترة قادمة ولا يوم بعيد عن فترته.
      // لحظة التسجيل نفسها قد تتأخر عن يومها (تسجيل رجعي).
      // مفتاح صيام يومه هو يوم التسجيل نفسه.
      _requireDateKeyNotAfterExport(dateKey, exportedAt);
      _requireRegistrationMoment(recordedAt, dateKey, exportedAt);
      final day = _dateOfKey(dateKey);
      if (_dayGap(period.start, day) < -_slackDays ||
          _dayGap(day, period.end) < -_slackDays) {
        throw const _Corrupt();
      }
      if (type == WorshipType.fasting && periodKey != 'fasting:day:$dateKey') {
        throw const _Corrupt();
      }
      checkIns.add(
        WorshipCheckIn(
          type: type,
          periodKey: periodKey,
          dateKey: dateKey,
          done: _bool(entry['done']),
          recordedAt: recordedAt,
        ),
      );
    }

    // الورد اختياري في الصيغة: نسخة أقدم بلا قسمه تُستورد
    // ببداية ختمة، وحاضرًا يُتحقق منه بصرامة كالباقي.
    var wirdState = const WirdState();
    final wirdEntries = <WirdDayEntry>[];
    final rawWird = json['wird'];
    if (rawWird != null) {
      if (rawWird is! Map<String, dynamic>) throw const _Corrupt();
      final nextPage = rawWird['nextPage'];
      final completed = rawWird['completedKhatmas'];
      if (nextPage is! int ||
          nextPage < 1 ||
          nextPage > mushafPages ||
          completed is! int ||
          completed < 0 ||
          completed > 100000) {
        throw const _Corrupt();
      }
      final khatmaStartedAt = rawWird['khatmaStartedAtMs'] == null
          ? null
          : _moment(rawWird['khatmaStartedAtMs']);
      if (khatmaStartedAt != null) {
        _requireNotAfterExport(khatmaStartedAt, exportedAt);
      }
      wirdState = WirdState(
        nextPage: nextPage,
        completedKhatmas: completed,
        khatmaStartedAt: khatmaStartedAt,
      );
      final seenDays = <String>{};
      for (final entry in _list(rawWird, 'entries')) {
        final dateKey = _dateKey(entry['dateKey']);
        final pages = entry['pages'];
        if (pages is! int ||
            pages < 0 ||
            pages > mushafPages * 10 ||
            !seenDays.add(dateKey)) {
          throw const _Corrupt();
        }
        final recordedAt = _moment(entry['recordedAtMs']);
        _requireDateKeyNotAfterExport(dateKey, exportedAt);
        _requireRegistrationMoment(recordedAt, dateKey, exportedAt);
        wirdEntries.add(
          WirdDayEntry(dateKey: dateKey, pages: pages, recordedAt: recordedAt),
        );
      }
    }

    // السنن اختيارية في الصيغة: نسخة أقدم بلا قسمها تُستورد
    // بلا تسجيلات (وإعدادها يرجع مغلقًا)، وحاضرًا يُتحقق منه
    // بصرامة كالباقي.
    final sunnahCheckIns = <SunnahCheckIn>[];
    if (json['sunnahCheckIns'] != null) {
      final seenSunnah = <String>{};
      for (final entry in _list(json, 'sunnahCheckIns')) {
        final dateKey = _dateKey(entry['dateKey']);
        final item = SunnahItem.values
            .where((i) => i.name == entry['item'])
            .firstOrNull;
        if (item == null || !seenSunnah.add('$dateKey/${item.name}')) {
          throw const _Corrupt();
        }
        final recordedAt = _moment(entry['recordedAtMs']);
        _requireDateKeyNotAfterExport(dateKey, exportedAt);
        _requireRegistrationMoment(recordedAt, dateKey, exportedAt);
        sunnahCheckIns.add(
          SunnahCheckIn(
            dateKey: dateKey,
            item: item,
            done: _bool(entry['done']),
            recordedAt: recordedAt,
          ),
        );
      }
    }

    return IwanBackup(
      exportedAt: exportedAt,
      settings: settings,
      records: records,
      qadaMovements: movements,
      worshipCheckIns: checkIns,
      wirdState: wirdState,
      wirdEntries: wirdEntries,
      sunnahCheckIns: sunnahCheckIns,
    );
  }

  static List<Map<String, dynamic>> _list(
    Map<String, dynamic> json,
    String key,
  ) {
    final value = json[key];
    if (value is! List || value.length > 500000) throw const _Corrupt();
    return [
      for (final entry in value)
        if (entry is Map<String, dynamic>) entry else throw const _Corrupt(),
    ];
  }

  static bool _bool(Object? value) =>
      value is bool ? value : throw const _Corrupt();

  static PrayerId _obligatoryPrayer(Object? name) {
    final prayer = PrayerId.obligatory.where((p) => p.name == name).firstOrNull;
    if (prayer == null) throw const _Corrupt();
    return prayer;
  }

  /// مفتاح يوم «2026-12-19» حقيقي (لا ٢٩ فبراير في سنة بسيطة).
  static String _dateKey(Object? value) {
    if (value is! String) throw const _Corrupt();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null) throw const _Corrupt();
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      throw const _Corrupt();
    }
    return value;
  }

  /// لحظة epoch معقولة (٢٠٠٠–٢١٠٠)؛ خارجها ملف معبث به.
  static DateTime _moment(Object? value) {
    if (value is! int) throw const _Corrupt();
    final moment = DateTime.fromMillisecondsSinceEpoch(value);
    if (moment.year < 2000 || moment.year > 2100) throw const _Corrupt();
    return moment;
  }

  /// هامش الاتساق الزمني بالأيام: اختلاف المنطقة الزمنية بين
  /// هاتفي التصدير والاستيراد (حتى يوم كامل تقريبًا) وتسجيل
  /// حول منتصف الليل وانحراف ساعة بسيط، دون قبول تناقضات
  /// بأسابيع أو سنوات.
  static const _slackDays = 2;
  static const _clockSlack = Duration(days: _slackDays);

  static DateTime _dateOfKey(String dateKey) {
    final parts = dateKey.split('-');
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  /// فرق الأيام التقويمية من يوم [from] إلى يوم [to] بعلامته،
  /// بلا أثر لوقت اليوم أو التوقيت الصيفي.
  static int _dayGap(DateTime from, DateTime to) {
    final a = from.toLocal();
    final b = to.toLocal();
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }

  /// لحظة لا تأتي بعد لحظة التصدير إلا ضمن الهامش.
  static void _requireNotAfterExport(DateTime moment, DateTime exportedAt) {
    if (moment.isAfter(exportedAt.add(_clockSlack))) {
      throw const _Corrupt();
    }
  }

  /// يوم مسجل لا يأتي بعد يوم التصدير إلا ضمن الهامش.
  static void _requireDateKeyNotAfterExport(
    String dateKey,
    DateTime exportedAt,
  ) {
    if (_dayGap(exportedAt, _dateOfKey(dateKey)) > _slackDays) {
      throw const _Corrupt();
    }
  }

  /// لحظة حول يومها المسجل ضمن الهامش في الاتجاهين.
  static void _requireMomentNearDateKey(DateTime moment, String dateKey) {
    if (_dayGap(_dateOfKey(dateKey), moment).abs() > _slackDays) {
      throw const _Corrupt();
    }
  }

  /// لحظة تسجيل فعل للمستخدم (أداء صلاة أو تسجيل عبادة):
  /// لا تسبق يومها المسجل إلا ضمن الهامش، ولا تأتي بعد
  /// لحظة التصدير إلا ضمنه، لكنها قد تتأخر عن يومها بلا
  /// حدّ مشروع: لمس «صلّيت» على إشعار باقٍ في الدرج بعد
  /// أيام، وتحرير يوم سابق، وتسجيل عبادة رجعيًا كلها أفعال
  /// ينتجها التطبيق نفسه. قيدها حول يومها كان يرفض نسخة
  /// صدّرها التطبيق، فلا يُستورد ما صُدّر.
  static void _requireRegistrationMoment(
    DateTime moment,
    String dateKey,
    DateTime exportedAt,
  ) {
    if (_dayGap(_dateOfKey(dateKey), moment) < -_slackDays) {
      throw const _Corrupt();
    }
    _requireNotAfterExport(moment, exportedAt);
  }

  /// رقم إعادة الإضافة في مفتاح مصدر إضافة تلقائية مطابق
  /// لأصلها وصلاتها: صفر للمفتاح الأساسي، ورقم موجب لصيغة
  /// إعادة الإضافة بعد تراجع، وnull لما لا ينتجه التطبيق.
  static int? _autoAddReaddIndex(
    String sourceKey,
    String originDateKey,
    PrayerId prayer,
  ) {
    final base = 'auto:$originDateKey:${prayer.name}';
    if (sourceKey == base) return 0;
    final prefix = '$base:readd:';
    if (!sourceKey.startsWith(prefix)) return null;
    final rest = sourceKey.substring(prefix.length);
    final index = int.tryParse(rest);
    // الصيغة القانونية فقط: لا أصفار بادئة ولا إشارة ولا فراغات.
    if (index == null || index < 1 || rest != '$index') return null;
    return index;
  }

  /// معرف الإضافة التلقائية التي يتراجع عنها مفتاح مصدر،
  /// إن كان بصيغة التراجع المطابقة لأصله وصلاته، وإلا null.
  static int? _undoTargetId(
    String sourceKey,
    String originDateKey,
    PrayerId prayer,
  ) {
    final marker = sourceKey.lastIndexOf(':undo:');
    if (marker < 0) return null;
    final targetKey = sourceKey.substring(0, marker);
    if (_autoAddReaddIndex(targetKey, originDateKey, prayer) == null) {
      return null;
    }
    final rest = sourceKey.substring(marker + ':undo:'.length);
    final id = int.tryParse(rest);
    if (id == null || id < 1 || id > _maxMovementId || rest != '$id') {
      return null;
    }
    return id;
  }

  /// مراجع الحركات بعضها إلى بعض بعد جمعها: كل تراجع يشير
  /// إلى إضافة تلقائية موجودة في النسخة نفسها بأصلها وصلاتها
  /// ومفتاحها، ولا تراجعان عن إضافة واحدة، وإعادة الإضافة
  /// رقمها لا يتجاوز ما تحمله إضافات أصلها الموجودة فعلًا
  /// (الإضافات التلقائية لا تُحذف في التطبيق، فعددها لا
  /// ينقص بعد إعادة إضافة مشروعة).
  static void _validateMovementReferences(List<QadaMovement> movements) {
    final byId = <int, QadaMovement>{
      for (final movement in movements)
        if (movement.id != null) movement.id!: movement,
    };
    final autoAddCounts = <String, int>{};
    for (final movement in movements) {
      if (!movement.isAutoAdd) continue;
      final key = '${movement.originDateKey}/${movement.prayer.name}';
      autoAddCounts[key] = (autoAddCounts[key] ?? 0) + 1;
    }
    final undoneIds = <int>{};
    for (final movement in movements) {
      final origin = movement.originDateKey;
      final sourceKey = movement.sourceKey;
      if (origin == null || sourceKey == null) continue;
      if (movement.isAutoAdd) {
        final readdIndex = _autoAddReaddIndex(
          sourceKey,
          origin,
          movement.prayer,
        )!;
        final count = autoAddCounts['$origin/${movement.prayer.name}'] ?? 0;
        if (readdIndex >= count) throw const _Corrupt();
      } else {
        // تراجع: فُحصت صيغته عند قراءته، وهنا مرجعه.
        final targetId = _undoTargetId(sourceKey, origin, movement.prayer)!;
        final target = byId[targetId];
        if (target == null ||
            !target.isAutoAdd ||
            target.prayer != movement.prayer ||
            target.originDateKey != origin ||
            sourceKey != '${target.sourceKey}:undo:$targetId' ||
            !undoneIds.add(targetId) ||
            (movement.id != null && movement.id! <= targetId)) {
          throw const _Corrupt();
        }
      }
    }
  }

  /// حدود فترة عبادة من مفتاحها، مع فحص صيغته كما ينتجها
  /// التطبيق: أسبوع صدقة يبدأ الاثنين دائمًا، وشهرها شهر
  /// تقويمي، ويوم صيام يوم بعينه.
  static ({DateTime start, DateTime end}) _validatePeriodKey(
    WorshipType type,
    String periodKey,
  ) {
    switch (type) {
      case WorshipType.charity:
        if (periodKey.startsWith('charity:week:')) {
          final start = _dateOfKey(
            _dateKey(periodKey.substring('charity:week:'.length)),
          );
          if (start.weekday != DateTime.monday) throw const _Corrupt();
          return (
            start: start,
            end: DateTime(start.year, start.month, start.day + 6),
          );
        } else if (periodKey.startsWith('charity:month:')) {
          final rest = periodKey.substring('charity:month:'.length);
          if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(rest)) {
            throw const _Corrupt();
          }
          final parts = rest.split('-');
          final year = int.parse(parts[0]);
          final month = int.parse(parts[1]);
          return (
            start: DateTime(year, month),
            end: DateTime(year, month + 1, 0),
          );
        } else {
          throw const _Corrupt();
        }
      case WorshipType.fasting:
        if (!periodKey.startsWith('fasting:day:')) throw const _Corrupt();
        final day = _dateOfKey(
          _dateKey(periodKey.substring('fasting:day:'.length)),
        );
        return (start: day, end: day);
    }
  }
}

class _Corrupt extends BackupException {
  const _Corrupt() : super('ملف النسخة تالف، فلم نستورده.');
}

/// اسم ملف النسخة المقترح عند الحفظ، بتاريخ اليوم.
String backupFileName(DateTime now) => 'iwan-backup-${dateKeyOf(now)}.json';
