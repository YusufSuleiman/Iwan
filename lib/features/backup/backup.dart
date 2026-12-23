// النسخ الاحتياطي لبيانات إيوان: ملف JSON واحد فيه كل بيانات
// المستخدم (سجلات الصلاة، سجل حركات القضاء، تسجيلات العبادات،
// والإعدادات) لينقله بين الهواتف أو يحفظه خارج التطبيق.
//
// الصيغة مُصدَّرة برقم إصدار، والتحقق عند الاستيراد صارم وكامل
// قبل لمس أي بيانات حالية: ملف تالف أو من إصدار أحدث يُرفض
// برسالة عربية واضحة ولا يضيع شيء. الأوقات لحظات epoch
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

/// حد أقصى لحجم ملف الاستيراد (بيانات سنوات طويلة أصغر بكثير).
const maxBackupBytes = 20 * 1024 * 1024;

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
    if (raw.length > maxBackupBytes) {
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
    final lat = settings.latitude;
    final lng = settings.longitude;
    if ((lat != null && (lat < -90 || lat > 90)) ||
        (lng != null && (lng < -180 || lng > 180))) {
      throw const _Corrupt();
    }

    final records = <PrayerRecord>[];
    final seenRecords = <String>{};
    for (final entry in _list(json, 'prayerRecords')) {
      final dateKey = _dateKey(entry['dateKey']);
      final prayer = _obligatoryPrayer(entry['prayer']);
      if (!seenRecords.add('$dateKey/${prayer.name}')) throw const _Corrupt();
      records.add(
        PrayerRecord(
          dateKey: dateKey,
          prayer: prayer,
          prayed: _bool(entry['prayed']),
          scheduledAt: _moment(entry['scheduledAtMs']),
          prayedAt: entry['prayedAtMs'] == null
              ? null
              : _moment(entry['prayedAtMs']),
          mosque: _bool(entry['mosque']),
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
      // اتساق الإشارة مع النوع كما ينتجه التطبيق دائمًا.
      if (((type == QadaMovementType.add || type == QadaMovementType.autoAdd) &&
              delta < 0) ||
          (type == QadaMovementType.deduct && delta > 0)) {
        throw const _Corrupt();
      }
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
      // الإضافة التلقائية كما ينتجها التطبيق دائمًا: صلاة واحدة
      // بتاريخها الأصلي ومفتاح مصدر يمنع ازدواجها؛ غير ذلك
      // ملف معبث به قد يبعث إضافات لا يمكن التراجع عنها.
      if (type == QadaMovementType.autoAdd &&
          (delta != 1 || originDateKey == null || sourceKey == null)) {
        throw const _Corrupt();
      }
      movements.add(
        QadaMovement(
          id: id as int?,
          type: type,
          prayer: _obligatoryPrayer(entry['prayer']),
          delta: delta,
          createdAt: _moment(entry['createdAtMs']),
          note: note as String?,
          originDateKey: originDateKey,
          sourceKey: sourceKey as String?,
        ),
      );
    }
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
      _validatePeriodKey(type, periodKey);
      if (!seenCheckIns.add('${type.name}/$periodKey')) {
        throw const _Corrupt();
      }
      checkIns.add(
        WorshipCheckIn(
          type: type,
          periodKey: periodKey,
          dateKey: _dateKey(entry['dateKey']),
          done: _bool(entry['done']),
          recordedAt: _moment(entry['recordedAtMs']),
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
      wirdState = WirdState(
        nextPage: nextPage,
        completedKhatmas: completed,
        khatmaStartedAt: rawWird['khatmaStartedAtMs'] == null
            ? null
            : _moment(rawWird['khatmaStartedAtMs']),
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
        wirdEntries.add(
          WirdDayEntry(
            dateKey: dateKey,
            pages: pages,
            recordedAt: _moment(entry['recordedAtMs']),
          ),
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
        sunnahCheckIns.add(
          SunnahCheckIn(
            dateKey: dateKey,
            item: item,
            done: _bool(entry['done']),
            recordedAt: _moment(entry['recordedAtMs']),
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

  static void _validatePeriodKey(WorshipType type, String periodKey) {
    switch (type) {
      case WorshipType.charity:
        if (periodKey.startsWith('charity:week:')) {
          _dateKey(periodKey.substring('charity:week:'.length));
        } else if (periodKey.startsWith('charity:month:')) {
          final rest = periodKey.substring('charity:month:'.length);
          if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(rest)) {
            throw const _Corrupt();
          }
        } else {
          throw const _Corrupt();
        }
      case WorshipType.fasting:
        if (!periodKey.startsWith('fasting:day:')) throw const _Corrupt();
        _dateKey(periodKey.substring('fasting:day:'.length));
    }
  }
}

class _Corrupt extends BackupException {
  const _Corrupt() : super('ملف النسخة تالف، فلم نستورده.');
}

/// اسم ملف النسخة المقترح عند الحفظ، بتاريخ اليوم.
String backupFileName(DateTime now) => 'iwan-backup-${dateKeyOf(now)}.json';
