// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'records_database.dart';

// ignore_for_file: type=lint
class $PrayerRecordRowsTable extends PrayerRecordRows
    with TableInfo<$PrayerRecordRowsTable, PrayerRecordRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerRecordRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerMeta = const VerificationMeta('prayer');
  @override
  late final GeneratedColumn<String> prayer = GeneratedColumn<String>(
    'prayer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayedMeta = const VerificationMeta('prayed');
  @override
  late final GeneratedColumn<bool> prayed = GeneratedColumn<bool>(
    'prayed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("prayed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _scheduledAtMsMeta = const VerificationMeta(
    'scheduledAtMs',
  );
  @override
  late final GeneratedColumn<int> scheduledAtMs = GeneratedColumn<int>(
    'scheduled_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayedAtMsMeta = const VerificationMeta(
    'prayedAtMs',
  );
  @override
  late final GeneratedColumn<int> prayedAtMs = GeneratedColumn<int>(
    'prayed_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mosqueMeta = const VerificationMeta('mosque');
  @override
  late final GeneratedColumn<bool> mosque = GeneratedColumn<bool>(
    'mosque',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("mosque" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    dateKey,
    prayer,
    prayed,
    scheduledAtMs,
    prayedAtMs,
    mosque,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_record_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<PrayerRecordRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('prayer')) {
      context.handle(
        _prayerMeta,
        prayer.isAcceptableOrUnknown(data['prayer']!, _prayerMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerMeta);
    }
    if (data.containsKey('prayed')) {
      context.handle(
        _prayedMeta,
        prayed.isAcceptableOrUnknown(data['prayed']!, _prayedMeta),
      );
    }
    if (data.containsKey('scheduled_at_ms')) {
      context.handle(
        _scheduledAtMsMeta,
        scheduledAtMs.isAcceptableOrUnknown(
          data['scheduled_at_ms']!,
          _scheduledAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMsMeta);
    }
    if (data.containsKey('prayed_at_ms')) {
      context.handle(
        _prayedAtMsMeta,
        prayedAtMs.isAcceptableOrUnknown(
          data['prayed_at_ms']!,
          _prayedAtMsMeta,
        ),
      );
    }
    if (data.containsKey('mosque')) {
      context.handle(
        _mosqueMeta,
        mosque.isAcceptableOrUnknown(data['mosque']!, _mosqueMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey, prayer};
  @override
  PrayerRecordRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PrayerRecordRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      prayer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer'],
      )!,
      prayed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}prayed'],
      )!,
      scheduledAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_at_ms'],
      )!,
      prayedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}prayed_at_ms'],
      ),
      mosque: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}mosque'],
      )!,
    );
  }

  @override
  $PrayerRecordRowsTable createAlias(String alias) {
    return $PrayerRecordRowsTable(attachedDatabase, alias);
  }
}

class PrayerRecordRow extends DataClass implements Insertable<PrayerRecordRow> {
  final String dateKey;
  final String prayer;
  final bool prayed;
  final int scheduledAtMs;
  final int? prayedAtMs;
  final bool mosque;
  const PrayerRecordRow({
    required this.dateKey,
    required this.prayer,
    required this.prayed,
    required this.scheduledAtMs,
    this.prayedAtMs,
    required this.mosque,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['prayer'] = Variable<String>(prayer);
    map['prayed'] = Variable<bool>(prayed);
    map['scheduled_at_ms'] = Variable<int>(scheduledAtMs);
    if (!nullToAbsent || prayedAtMs != null) {
      map['prayed_at_ms'] = Variable<int>(prayedAtMs);
    }
    map['mosque'] = Variable<bool>(mosque);
    return map;
  }

  PrayerRecordRowsCompanion toCompanion(bool nullToAbsent) {
    return PrayerRecordRowsCompanion(
      dateKey: Value(dateKey),
      prayer: Value(prayer),
      prayed: Value(prayed),
      scheduledAtMs: Value(scheduledAtMs),
      prayedAtMs: prayedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(prayedAtMs),
      mosque: Value(mosque),
    );
  }

  factory PrayerRecordRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PrayerRecordRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      prayer: serializer.fromJson<String>(json['prayer']),
      prayed: serializer.fromJson<bool>(json['prayed']),
      scheduledAtMs: serializer.fromJson<int>(json['scheduledAtMs']),
      prayedAtMs: serializer.fromJson<int?>(json['prayedAtMs']),
      mosque: serializer.fromJson<bool>(json['mosque']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'prayer': serializer.toJson<String>(prayer),
      'prayed': serializer.toJson<bool>(prayed),
      'scheduledAtMs': serializer.toJson<int>(scheduledAtMs),
      'prayedAtMs': serializer.toJson<int?>(prayedAtMs),
      'mosque': serializer.toJson<bool>(mosque),
    };
  }

  PrayerRecordRow copyWith({
    String? dateKey,
    String? prayer,
    bool? prayed,
    int? scheduledAtMs,
    Value<int?> prayedAtMs = const Value.absent(),
    bool? mosque,
  }) => PrayerRecordRow(
    dateKey: dateKey ?? this.dateKey,
    prayer: prayer ?? this.prayer,
    prayed: prayed ?? this.prayed,
    scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
    prayedAtMs: prayedAtMs.present ? prayedAtMs.value : this.prayedAtMs,
    mosque: mosque ?? this.mosque,
  );
  PrayerRecordRow copyWithCompanion(PrayerRecordRowsCompanion data) {
    return PrayerRecordRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      prayer: data.prayer.present ? data.prayer.value : this.prayer,
      prayed: data.prayed.present ? data.prayed.value : this.prayed,
      scheduledAtMs: data.scheduledAtMs.present
          ? data.scheduledAtMs.value
          : this.scheduledAtMs,
      prayedAtMs: data.prayedAtMs.present
          ? data.prayedAtMs.value
          : this.prayedAtMs,
      mosque: data.mosque.present ? data.mosque.value : this.mosque,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PrayerRecordRow(')
          ..write('dateKey: $dateKey, ')
          ..write('prayer: $prayer, ')
          ..write('prayed: $prayed, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('prayedAtMs: $prayedAtMs, ')
          ..write('mosque: $mosque')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(dateKey, prayer, prayed, scheduledAtMs, prayedAtMs, mosque);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PrayerRecordRow &&
          other.dateKey == this.dateKey &&
          other.prayer == this.prayer &&
          other.prayed == this.prayed &&
          other.scheduledAtMs == this.scheduledAtMs &&
          other.prayedAtMs == this.prayedAtMs &&
          other.mosque == this.mosque);
}

class PrayerRecordRowsCompanion extends UpdateCompanion<PrayerRecordRow> {
  final Value<String> dateKey;
  final Value<String> prayer;
  final Value<bool> prayed;
  final Value<int> scheduledAtMs;
  final Value<int?> prayedAtMs;
  final Value<bool> mosque;
  final Value<int> rowid;
  const PrayerRecordRowsCompanion({
    this.dateKey = const Value.absent(),
    this.prayer = const Value.absent(),
    this.prayed = const Value.absent(),
    this.scheduledAtMs = const Value.absent(),
    this.prayedAtMs = const Value.absent(),
    this.mosque = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrayerRecordRowsCompanion.insert({
    required String dateKey,
    required String prayer,
    this.prayed = const Value.absent(),
    required int scheduledAtMs,
    this.prayedAtMs = const Value.absent(),
    this.mosque = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       prayer = Value(prayer),
       scheduledAtMs = Value(scheduledAtMs);
  static Insertable<PrayerRecordRow> custom({
    Expression<String>? dateKey,
    Expression<String>? prayer,
    Expression<bool>? prayed,
    Expression<int>? scheduledAtMs,
    Expression<int>? prayedAtMs,
    Expression<bool>? mosque,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (prayer != null) 'prayer': prayer,
      if (prayed != null) 'prayed': prayed,
      if (scheduledAtMs != null) 'scheduled_at_ms': scheduledAtMs,
      if (prayedAtMs != null) 'prayed_at_ms': prayedAtMs,
      if (mosque != null) 'mosque': mosque,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrayerRecordRowsCompanion copyWith({
    Value<String>? dateKey,
    Value<String>? prayer,
    Value<bool>? prayed,
    Value<int>? scheduledAtMs,
    Value<int?>? prayedAtMs,
    Value<bool>? mosque,
    Value<int>? rowid,
  }) {
    return PrayerRecordRowsCompanion(
      dateKey: dateKey ?? this.dateKey,
      prayer: prayer ?? this.prayer,
      prayed: prayed ?? this.prayed,
      scheduledAtMs: scheduledAtMs ?? this.scheduledAtMs,
      prayedAtMs: prayedAtMs ?? this.prayedAtMs,
      mosque: mosque ?? this.mosque,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (prayer.present) {
      map['prayer'] = Variable<String>(prayer.value);
    }
    if (prayed.present) {
      map['prayed'] = Variable<bool>(prayed.value);
    }
    if (scheduledAtMs.present) {
      map['scheduled_at_ms'] = Variable<int>(scheduledAtMs.value);
    }
    if (prayedAtMs.present) {
      map['prayed_at_ms'] = Variable<int>(prayedAtMs.value);
    }
    if (mosque.present) {
      map['mosque'] = Variable<bool>(mosque.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerRecordRowsCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('prayer: $prayer, ')
          ..write('prayed: $prayed, ')
          ..write('scheduledAtMs: $scheduledAtMs, ')
          ..write('prayedAtMs: $prayedAtMs, ')
          ..write('mosque: $mosque, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QadaMovementRowsTable extends QadaMovementRows
    with TableInfo<$QadaMovementRowsTable, QadaMovementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QadaMovementRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerMeta = const VerificationMeta('prayer');
  @override
  late final GeneratedColumn<String> prayer = GeneratedColumn<String>(
    'prayer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deltaMeta = const VerificationMeta('delta');
  @override
  late final GeneratedColumn<int> delta = GeneratedColumn<int>(
    'delta',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _originDateKeyMeta = const VerificationMeta(
    'originDateKey',
  );
  @override
  late final GeneratedColumn<String> originDateKey = GeneratedColumn<String>(
    'origin_date_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceKeyMeta = const VerificationMeta(
    'sourceKey',
  );
  @override
  late final GeneratedColumn<String> sourceKey = GeneratedColumn<String>(
    'source_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    prayer,
    delta,
    createdAtMs,
    note,
    originDateKey,
    sourceKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'qada_movement_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<QadaMovementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('prayer')) {
      context.handle(
        _prayerMeta,
        prayer.isAcceptableOrUnknown(data['prayer']!, _prayerMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerMeta);
    }
    if (data.containsKey('delta')) {
      context.handle(
        _deltaMeta,
        delta.isAcceptableOrUnknown(data['delta']!, _deltaMeta),
      );
    } else if (isInserting) {
      context.missing(_deltaMeta);
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('origin_date_key')) {
      context.handle(
        _originDateKeyMeta,
        originDateKey.isAcceptableOrUnknown(
          data['origin_date_key']!,
          _originDateKeyMeta,
        ),
      );
    }
    if (data.containsKey('source_key')) {
      context.handle(
        _sourceKeyMeta,
        sourceKey.isAcceptableOrUnknown(data['source_key']!, _sourceKeyMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QadaMovementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QadaMovementRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      prayer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer'],
      )!,
      delta: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delta'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      originDateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_date_key'],
      ),
      sourceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_key'],
      ),
    );
  }

  @override
  $QadaMovementRowsTable createAlias(String alias) {
    return $QadaMovementRowsTable(attachedDatabase, alias);
  }
}

class QadaMovementRow extends DataClass implements Insertable<QadaMovementRow> {
  final int id;
  final String type;
  final String prayer;
  final int delta;
  final int createdAtMs;
  final String? note;
  final String? originDateKey;
  final String? sourceKey;
  const QadaMovementRow({
    required this.id,
    required this.type,
    required this.prayer,
    required this.delta,
    required this.createdAtMs,
    this.note,
    this.originDateKey,
    this.sourceKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['prayer'] = Variable<String>(prayer);
    map['delta'] = Variable<int>(delta);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || originDateKey != null) {
      map['origin_date_key'] = Variable<String>(originDateKey);
    }
    if (!nullToAbsent || sourceKey != null) {
      map['source_key'] = Variable<String>(sourceKey);
    }
    return map;
  }

  QadaMovementRowsCompanion toCompanion(bool nullToAbsent) {
    return QadaMovementRowsCompanion(
      id: Value(id),
      type: Value(type),
      prayer: Value(prayer),
      delta: Value(delta),
      createdAtMs: Value(createdAtMs),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      originDateKey: originDateKey == null && nullToAbsent
          ? const Value.absent()
          : Value(originDateKey),
      sourceKey: sourceKey == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceKey),
    );
  }

  factory QadaMovementRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QadaMovementRow(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      prayer: serializer.fromJson<String>(json['prayer']),
      delta: serializer.fromJson<int>(json['delta']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      note: serializer.fromJson<String?>(json['note']),
      originDateKey: serializer.fromJson<String?>(json['originDateKey']),
      sourceKey: serializer.fromJson<String?>(json['sourceKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'prayer': serializer.toJson<String>(prayer),
      'delta': serializer.toJson<int>(delta),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'note': serializer.toJson<String?>(note),
      'originDateKey': serializer.toJson<String?>(originDateKey),
      'sourceKey': serializer.toJson<String?>(sourceKey),
    };
  }

  QadaMovementRow copyWith({
    int? id,
    String? type,
    String? prayer,
    int? delta,
    int? createdAtMs,
    Value<String?> note = const Value.absent(),
    Value<String?> originDateKey = const Value.absent(),
    Value<String?> sourceKey = const Value.absent(),
  }) => QadaMovementRow(
    id: id ?? this.id,
    type: type ?? this.type,
    prayer: prayer ?? this.prayer,
    delta: delta ?? this.delta,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    note: note.present ? note.value : this.note,
    originDateKey: originDateKey.present
        ? originDateKey.value
        : this.originDateKey,
    sourceKey: sourceKey.present ? sourceKey.value : this.sourceKey,
  );
  QadaMovementRow copyWithCompanion(QadaMovementRowsCompanion data) {
    return QadaMovementRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      prayer: data.prayer.present ? data.prayer.value : this.prayer,
      delta: data.delta.present ? data.delta.value : this.delta,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      note: data.note.present ? data.note.value : this.note,
      originDateKey: data.originDateKey.present
          ? data.originDateKey.value
          : this.originDateKey,
      sourceKey: data.sourceKey.present ? data.sourceKey.value : this.sourceKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QadaMovementRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('prayer: $prayer, ')
          ..write('delta: $delta, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('note: $note, ')
          ..write('originDateKey: $originDateKey, ')
          ..write('sourceKey: $sourceKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    prayer,
    delta,
    createdAtMs,
    note,
    originDateKey,
    sourceKey,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QadaMovementRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.prayer == this.prayer &&
          other.delta == this.delta &&
          other.createdAtMs == this.createdAtMs &&
          other.note == this.note &&
          other.originDateKey == this.originDateKey &&
          other.sourceKey == this.sourceKey);
}

class QadaMovementRowsCompanion extends UpdateCompanion<QadaMovementRow> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> prayer;
  final Value<int> delta;
  final Value<int> createdAtMs;
  final Value<String?> note;
  final Value<String?> originDateKey;
  final Value<String?> sourceKey;
  const QadaMovementRowsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.prayer = const Value.absent(),
    this.delta = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.note = const Value.absent(),
    this.originDateKey = const Value.absent(),
    this.sourceKey = const Value.absent(),
  });
  QadaMovementRowsCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String prayer,
    required int delta,
    required int createdAtMs,
    this.note = const Value.absent(),
    this.originDateKey = const Value.absent(),
    this.sourceKey = const Value.absent(),
  }) : type = Value(type),
       prayer = Value(prayer),
       delta = Value(delta),
       createdAtMs = Value(createdAtMs);
  static Insertable<QadaMovementRow> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? prayer,
    Expression<int>? delta,
    Expression<int>? createdAtMs,
    Expression<String>? note,
    Expression<String>? originDateKey,
    Expression<String>? sourceKey,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (prayer != null) 'prayer': prayer,
      if (delta != null) 'delta': delta,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (note != null) 'note': note,
      if (originDateKey != null) 'origin_date_key': originDateKey,
      if (sourceKey != null) 'source_key': sourceKey,
    });
  }

  QadaMovementRowsCompanion copyWith({
    Value<int>? id,
    Value<String>? type,
    Value<String>? prayer,
    Value<int>? delta,
    Value<int>? createdAtMs,
    Value<String?>? note,
    Value<String?>? originDateKey,
    Value<String?>? sourceKey,
  }) {
    return QadaMovementRowsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      prayer: prayer ?? this.prayer,
      delta: delta ?? this.delta,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      note: note ?? this.note,
      originDateKey: originDateKey ?? this.originDateKey,
      sourceKey: sourceKey ?? this.sourceKey,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (prayer.present) {
      map['prayer'] = Variable<String>(prayer.value);
    }
    if (delta.present) {
      map['delta'] = Variable<int>(delta.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (originDateKey.present) {
      map['origin_date_key'] = Variable<String>(originDateKey.value);
    }
    if (sourceKey.present) {
      map['source_key'] = Variable<String>(sourceKey.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QadaMovementRowsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('prayer: $prayer, ')
          ..write('delta: $delta, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('note: $note, ')
          ..write('originDateKey: $originDateKey, ')
          ..write('sourceKey: $sourceKey')
          ..write(')'))
        .toString();
  }
}

class $WorshipCheckInRowsTable extends WorshipCheckInRows
    with TableInfo<$WorshipCheckInRowsTable, WorshipCheckInRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WorshipCheckInRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _periodKeyMeta = const VerificationMeta(
    'periodKey',
  );
  @override
  late final GeneratedColumn<String> periodKey = GeneratedColumn<String>(
    'period_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    type,
    periodKey,
    dateKey,
    done,
    recordedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'worship_check_in_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<WorshipCheckInRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('period_key')) {
      context.handle(
        _periodKeyMeta,
        periodKey.isAcceptableOrUnknown(data['period_key']!, _periodKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_periodKeyMeta);
    }
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {type, periodKey};
  @override
  WorshipCheckInRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WorshipCheckInRow(
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      periodKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}period_key'],
      )!,
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  $WorshipCheckInRowsTable createAlias(String alias) {
    return $WorshipCheckInRowsTable(attachedDatabase, alias);
  }
}

class WorshipCheckInRow extends DataClass
    implements Insertable<WorshipCheckInRow> {
  final String type;
  final String periodKey;
  final String dateKey;
  final bool done;
  final int recordedAtMs;
  const WorshipCheckInRow({
    required this.type,
    required this.periodKey,
    required this.dateKey,
    required this.done,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['type'] = Variable<String>(type);
    map['period_key'] = Variable<String>(periodKey);
    map['date_key'] = Variable<String>(dateKey);
    map['done'] = Variable<bool>(done);
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  WorshipCheckInRowsCompanion toCompanion(bool nullToAbsent) {
    return WorshipCheckInRowsCompanion(
      type: Value(type),
      periodKey: Value(periodKey),
      dateKey: Value(dateKey),
      done: Value(done),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory WorshipCheckInRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WorshipCheckInRow(
      type: serializer.fromJson<String>(json['type']),
      periodKey: serializer.fromJson<String>(json['periodKey']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      done: serializer.fromJson<bool>(json['done']),
      recordedAtMs: serializer.fromJson<int>(json['recordedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'type': serializer.toJson<String>(type),
      'periodKey': serializer.toJson<String>(periodKey),
      'dateKey': serializer.toJson<String>(dateKey),
      'done': serializer.toJson<bool>(done),
      'recordedAtMs': serializer.toJson<int>(recordedAtMs),
    };
  }

  WorshipCheckInRow copyWith({
    String? type,
    String? periodKey,
    String? dateKey,
    bool? done,
    int? recordedAtMs,
  }) => WorshipCheckInRow(
    type: type ?? this.type,
    periodKey: periodKey ?? this.periodKey,
    dateKey: dateKey ?? this.dateKey,
    done: done ?? this.done,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
  );
  WorshipCheckInRow copyWithCompanion(WorshipCheckInRowsCompanion data) {
    return WorshipCheckInRow(
      type: data.type.present ? data.type.value : this.type,
      periodKey: data.periodKey.present ? data.periodKey.value : this.periodKey,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      done: data.done.present ? data.done.value : this.done,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WorshipCheckInRow(')
          ..write('type: $type, ')
          ..write('periodKey: $periodKey, ')
          ..write('dateKey: $dateKey, ')
          ..write('done: $done, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(type, periodKey, dateKey, done, recordedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WorshipCheckInRow &&
          other.type == this.type &&
          other.periodKey == this.periodKey &&
          other.dateKey == this.dateKey &&
          other.done == this.done &&
          other.recordedAtMs == this.recordedAtMs);
}

class WorshipCheckInRowsCompanion extends UpdateCompanion<WorshipCheckInRow> {
  final Value<String> type;
  final Value<String> periodKey;
  final Value<String> dateKey;
  final Value<bool> done;
  final Value<int> recordedAtMs;
  final Value<int> rowid;
  const WorshipCheckInRowsCompanion({
    this.type = const Value.absent(),
    this.periodKey = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.done = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WorshipCheckInRowsCompanion.insert({
    required String type,
    required String periodKey,
    required String dateKey,
    this.done = const Value.absent(),
    required int recordedAtMs,
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       periodKey = Value(periodKey),
       dateKey = Value(dateKey),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<WorshipCheckInRow> custom({
    Expression<String>? type,
    Expression<String>? periodKey,
    Expression<String>? dateKey,
    Expression<bool>? done,
    Expression<int>? recordedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (type != null) 'type': type,
      if (periodKey != null) 'period_key': periodKey,
      if (dateKey != null) 'date_key': dateKey,
      if (done != null) 'done': done,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WorshipCheckInRowsCompanion copyWith({
    Value<String>? type,
    Value<String>? periodKey,
    Value<String>? dateKey,
    Value<bool>? done,
    Value<int>? recordedAtMs,
    Value<int>? rowid,
  }) {
    return WorshipCheckInRowsCompanion(
      type: type ?? this.type,
      periodKey: periodKey ?? this.periodKey,
      dateKey: dateKey ?? this.dateKey,
      done: done ?? this.done,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (periodKey.present) {
      map['period_key'] = Variable<String>(periodKey.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WorshipCheckInRowsCompanion(')
          ..write('type: $type, ')
          ..write('periodKey: $periodKey, ')
          ..write('dateKey: $dateKey, ')
          ..write('done: $done, ')
          ..write('recordedAtMs: $recordedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $WirdStateRowsTable extends WirdStateRows
    with TableInfo<$WirdStateRowsTable, WirdStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WirdStateRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextPageMeta = const VerificationMeta(
    'nextPage',
  );
  @override
  late final GeneratedColumn<int> nextPage = GeneratedColumn<int>(
    'next_page',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _completedKhatmasMeta = const VerificationMeta(
    'completedKhatmas',
  );
  @override
  late final GeneratedColumn<int> completedKhatmas = GeneratedColumn<int>(
    'completed_khatmas',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _khatmaStartedAtMsMeta = const VerificationMeta(
    'khatmaStartedAtMs',
  );
  @override
  late final GeneratedColumn<int> khatmaStartedAtMs = GeneratedColumn<int>(
    'khatma_started_at_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    nextPage,
    completedKhatmas,
    khatmaStartedAtMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wird_state_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<WirdStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('next_page')) {
      context.handle(
        _nextPageMeta,
        nextPage.isAcceptableOrUnknown(data['next_page']!, _nextPageMeta),
      );
    }
    if (data.containsKey('completed_khatmas')) {
      context.handle(
        _completedKhatmasMeta,
        completedKhatmas.isAcceptableOrUnknown(
          data['completed_khatmas']!,
          _completedKhatmasMeta,
        ),
      );
    }
    if (data.containsKey('khatma_started_at_ms')) {
      context.handle(
        _khatmaStartedAtMsMeta,
        khatmaStartedAtMs.isAcceptableOrUnknown(
          data['khatma_started_at_ms']!,
          _khatmaStartedAtMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  WirdStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WirdStateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      nextPage: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_page'],
      )!,
      completedKhatmas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_khatmas'],
      )!,
      khatmaStartedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}khatma_started_at_ms'],
      ),
    );
  }

  @override
  $WirdStateRowsTable createAlias(String alias) {
    return $WirdStateRowsTable(attachedDatabase, alias);
  }
}

class WirdStateRow extends DataClass implements Insertable<WirdStateRow> {
  final int id;
  final int nextPage;
  final int completedKhatmas;
  final int? khatmaStartedAtMs;
  const WirdStateRow({
    required this.id,
    required this.nextPage,
    required this.completedKhatmas,
    this.khatmaStartedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['next_page'] = Variable<int>(nextPage);
    map['completed_khatmas'] = Variable<int>(completedKhatmas);
    if (!nullToAbsent || khatmaStartedAtMs != null) {
      map['khatma_started_at_ms'] = Variable<int>(khatmaStartedAtMs);
    }
    return map;
  }

  WirdStateRowsCompanion toCompanion(bool nullToAbsent) {
    return WirdStateRowsCompanion(
      id: Value(id),
      nextPage: Value(nextPage),
      completedKhatmas: Value(completedKhatmas),
      khatmaStartedAtMs: khatmaStartedAtMs == null && nullToAbsent
          ? const Value.absent()
          : Value(khatmaStartedAtMs),
    );
  }

  factory WirdStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WirdStateRow(
      id: serializer.fromJson<int>(json['id']),
      nextPage: serializer.fromJson<int>(json['nextPage']),
      completedKhatmas: serializer.fromJson<int>(json['completedKhatmas']),
      khatmaStartedAtMs: serializer.fromJson<int?>(json['khatmaStartedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'nextPage': serializer.toJson<int>(nextPage),
      'completedKhatmas': serializer.toJson<int>(completedKhatmas),
      'khatmaStartedAtMs': serializer.toJson<int?>(khatmaStartedAtMs),
    };
  }

  WirdStateRow copyWith({
    int? id,
    int? nextPage,
    int? completedKhatmas,
    Value<int?> khatmaStartedAtMs = const Value.absent(),
  }) => WirdStateRow(
    id: id ?? this.id,
    nextPage: nextPage ?? this.nextPage,
    completedKhatmas: completedKhatmas ?? this.completedKhatmas,
    khatmaStartedAtMs: khatmaStartedAtMs.present
        ? khatmaStartedAtMs.value
        : this.khatmaStartedAtMs,
  );
  WirdStateRow copyWithCompanion(WirdStateRowsCompanion data) {
    return WirdStateRow(
      id: data.id.present ? data.id.value : this.id,
      nextPage: data.nextPage.present ? data.nextPage.value : this.nextPage,
      completedKhatmas: data.completedKhatmas.present
          ? data.completedKhatmas.value
          : this.completedKhatmas,
      khatmaStartedAtMs: data.khatmaStartedAtMs.present
          ? data.khatmaStartedAtMs.value
          : this.khatmaStartedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WirdStateRow(')
          ..write('id: $id, ')
          ..write('nextPage: $nextPage, ')
          ..write('completedKhatmas: $completedKhatmas, ')
          ..write('khatmaStartedAtMs: $khatmaStartedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, nextPage, completedKhatmas, khatmaStartedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WirdStateRow &&
          other.id == this.id &&
          other.nextPage == this.nextPage &&
          other.completedKhatmas == this.completedKhatmas &&
          other.khatmaStartedAtMs == this.khatmaStartedAtMs);
}

class WirdStateRowsCompanion extends UpdateCompanion<WirdStateRow> {
  final Value<int> id;
  final Value<int> nextPage;
  final Value<int> completedKhatmas;
  final Value<int?> khatmaStartedAtMs;
  const WirdStateRowsCompanion({
    this.id = const Value.absent(),
    this.nextPage = const Value.absent(),
    this.completedKhatmas = const Value.absent(),
    this.khatmaStartedAtMs = const Value.absent(),
  });
  WirdStateRowsCompanion.insert({
    this.id = const Value.absent(),
    this.nextPage = const Value.absent(),
    this.completedKhatmas = const Value.absent(),
    this.khatmaStartedAtMs = const Value.absent(),
  });
  static Insertable<WirdStateRow> custom({
    Expression<int>? id,
    Expression<int>? nextPage,
    Expression<int>? completedKhatmas,
    Expression<int>? khatmaStartedAtMs,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nextPage != null) 'next_page': nextPage,
      if (completedKhatmas != null) 'completed_khatmas': completedKhatmas,
      if (khatmaStartedAtMs != null) 'khatma_started_at_ms': khatmaStartedAtMs,
    });
  }

  WirdStateRowsCompanion copyWith({
    Value<int>? id,
    Value<int>? nextPage,
    Value<int>? completedKhatmas,
    Value<int?>? khatmaStartedAtMs,
  }) {
    return WirdStateRowsCompanion(
      id: id ?? this.id,
      nextPage: nextPage ?? this.nextPage,
      completedKhatmas: completedKhatmas ?? this.completedKhatmas,
      khatmaStartedAtMs: khatmaStartedAtMs ?? this.khatmaStartedAtMs,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (nextPage.present) {
      map['next_page'] = Variable<int>(nextPage.value);
    }
    if (completedKhatmas.present) {
      map['completed_khatmas'] = Variable<int>(completedKhatmas.value);
    }
    if (khatmaStartedAtMs.present) {
      map['khatma_started_at_ms'] = Variable<int>(khatmaStartedAtMs.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WirdStateRowsCompanion(')
          ..write('id: $id, ')
          ..write('nextPage: $nextPage, ')
          ..write('completedKhatmas: $completedKhatmas, ')
          ..write('khatmaStartedAtMs: $khatmaStartedAtMs')
          ..write(')'))
        .toString();
  }
}

class $WirdDayRowsTable extends WirdDayRows
    with TableInfo<$WirdDayRowsTable, WirdDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WirdDayRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagesMeta = const VerificationMeta('pages');
  @override
  late final GeneratedColumn<int> pages = GeneratedColumn<int>(
    'pages',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [dateKey, pages, recordedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wird_day_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<WirdDayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('pages')) {
      context.handle(
        _pagesMeta,
        pages.isAcceptableOrUnknown(data['pages']!, _pagesMeta),
      );
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey};
  @override
  WirdDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WirdDayRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      pages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pages'],
      )!,
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  $WirdDayRowsTable createAlias(String alias) {
    return $WirdDayRowsTable(attachedDatabase, alias);
  }
}

class WirdDayRow extends DataClass implements Insertable<WirdDayRow> {
  final String dateKey;
  final int pages;
  final int recordedAtMs;
  const WirdDayRow({
    required this.dateKey,
    required this.pages,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['pages'] = Variable<int>(pages);
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  WirdDayRowsCompanion toCompanion(bool nullToAbsent) {
    return WirdDayRowsCompanion(
      dateKey: Value(dateKey),
      pages: Value(pages),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory WirdDayRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WirdDayRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      pages: serializer.fromJson<int>(json['pages']),
      recordedAtMs: serializer.fromJson<int>(json['recordedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'pages': serializer.toJson<int>(pages),
      'recordedAtMs': serializer.toJson<int>(recordedAtMs),
    };
  }

  WirdDayRow copyWith({String? dateKey, int? pages, int? recordedAtMs}) =>
      WirdDayRow(
        dateKey: dateKey ?? this.dateKey,
        pages: pages ?? this.pages,
        recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      );
  WirdDayRow copyWithCompanion(WirdDayRowsCompanion data) {
    return WirdDayRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      pages: data.pages.present ? data.pages.value : this.pages,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WirdDayRow(')
          ..write('dateKey: $dateKey, ')
          ..write('pages: $pages, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dateKey, pages, recordedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WirdDayRow &&
          other.dateKey == this.dateKey &&
          other.pages == this.pages &&
          other.recordedAtMs == this.recordedAtMs);
}

class WirdDayRowsCompanion extends UpdateCompanion<WirdDayRow> {
  final Value<String> dateKey;
  final Value<int> pages;
  final Value<int> recordedAtMs;
  final Value<int> rowid;
  const WirdDayRowsCompanion({
    this.dateKey = const Value.absent(),
    this.pages = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WirdDayRowsCompanion.insert({
    required String dateKey,
    this.pages = const Value.absent(),
    required int recordedAtMs,
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<WirdDayRow> custom({
    Expression<String>? dateKey,
    Expression<int>? pages,
    Expression<int>? recordedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (pages != null) 'pages': pages,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WirdDayRowsCompanion copyWith({
    Value<String>? dateKey,
    Value<int>? pages,
    Value<int>? recordedAtMs,
    Value<int>? rowid,
  }) {
    return WirdDayRowsCompanion(
      dateKey: dateKey ?? this.dateKey,
      pages: pages ?? this.pages,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (pages.present) {
      map['pages'] = Variable<int>(pages.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WirdDayRowsCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('pages: $pages, ')
          ..write('recordedAtMs: $recordedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SunnahCheckInRowsTable extends SunnahCheckInRows
    with TableInfo<$SunnahCheckInRowsTable, SunnahCheckInRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SunnahCheckInRowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemMeta = const VerificationMeta('item');
  @override
  late final GeneratedColumn<String> item = GeneratedColumn<String>(
    'item',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doneMeta = const VerificationMeta('done');
  @override
  late final GeneratedColumn<bool> done = GeneratedColumn<bool>(
    'done',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("done" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _recordedAtMsMeta = const VerificationMeta(
    'recordedAtMs',
  );
  @override
  late final GeneratedColumn<int> recordedAtMs = GeneratedColumn<int>(
    'recorded_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [dateKey, item, done, recordedAtMs];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sunnah_check_in_rows';
  @override
  VerificationContext validateIntegrity(
    Insertable<SunnahCheckInRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('item')) {
      context.handle(
        _itemMeta,
        item.isAcceptableOrUnknown(data['item']!, _itemMeta),
      );
    } else if (isInserting) {
      context.missing(_itemMeta);
    }
    if (data.containsKey('done')) {
      context.handle(
        _doneMeta,
        done.isAcceptableOrUnknown(data['done']!, _doneMeta),
      );
    }
    if (data.containsKey('recorded_at_ms')) {
      context.handle(
        _recordedAtMsMeta,
        recordedAtMs.isAcceptableOrUnknown(
          data['recorded_at_ms']!,
          _recordedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMsMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey, item};
  @override
  SunnahCheckInRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SunnahCheckInRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      item: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item'],
      )!,
      done: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}done'],
      )!,
      recordedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}recorded_at_ms'],
      )!,
    );
  }

  @override
  $SunnahCheckInRowsTable createAlias(String alias) {
    return $SunnahCheckInRowsTable(attachedDatabase, alias);
  }
}

class SunnahCheckInRow extends DataClass
    implements Insertable<SunnahCheckInRow> {
  final String dateKey;
  final String item;
  final bool done;
  final int recordedAtMs;
  const SunnahCheckInRow({
    required this.dateKey,
    required this.item,
    required this.done,
    required this.recordedAtMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['item'] = Variable<String>(item);
    map['done'] = Variable<bool>(done);
    map['recorded_at_ms'] = Variable<int>(recordedAtMs);
    return map;
  }

  SunnahCheckInRowsCompanion toCompanion(bool nullToAbsent) {
    return SunnahCheckInRowsCompanion(
      dateKey: Value(dateKey),
      item: Value(item),
      done: Value(done),
      recordedAtMs: Value(recordedAtMs),
    );
  }

  factory SunnahCheckInRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SunnahCheckInRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      item: serializer.fromJson<String>(json['item']),
      done: serializer.fromJson<bool>(json['done']),
      recordedAtMs: serializer.fromJson<int>(json['recordedAtMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'item': serializer.toJson<String>(item),
      'done': serializer.toJson<bool>(done),
      'recordedAtMs': serializer.toJson<int>(recordedAtMs),
    };
  }

  SunnahCheckInRow copyWith({
    String? dateKey,
    String? item,
    bool? done,
    int? recordedAtMs,
  }) => SunnahCheckInRow(
    dateKey: dateKey ?? this.dateKey,
    item: item ?? this.item,
    done: done ?? this.done,
    recordedAtMs: recordedAtMs ?? this.recordedAtMs,
  );
  SunnahCheckInRow copyWithCompanion(SunnahCheckInRowsCompanion data) {
    return SunnahCheckInRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      item: data.item.present ? data.item.value : this.item,
      done: data.done.present ? data.done.value : this.done,
      recordedAtMs: data.recordedAtMs.present
          ? data.recordedAtMs.value
          : this.recordedAtMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SunnahCheckInRow(')
          ..write('dateKey: $dateKey, ')
          ..write('item: $item, ')
          ..write('done: $done, ')
          ..write('recordedAtMs: $recordedAtMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dateKey, item, done, recordedAtMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SunnahCheckInRow &&
          other.dateKey == this.dateKey &&
          other.item == this.item &&
          other.done == this.done &&
          other.recordedAtMs == this.recordedAtMs);
}

class SunnahCheckInRowsCompanion extends UpdateCompanion<SunnahCheckInRow> {
  final Value<String> dateKey;
  final Value<String> item;
  final Value<bool> done;
  final Value<int> recordedAtMs;
  final Value<int> rowid;
  const SunnahCheckInRowsCompanion({
    this.dateKey = const Value.absent(),
    this.item = const Value.absent(),
    this.done = const Value.absent(),
    this.recordedAtMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SunnahCheckInRowsCompanion.insert({
    required String dateKey,
    required String item,
    this.done = const Value.absent(),
    required int recordedAtMs,
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       item = Value(item),
       recordedAtMs = Value(recordedAtMs);
  static Insertable<SunnahCheckInRow> custom({
    Expression<String>? dateKey,
    Expression<String>? item,
    Expression<bool>? done,
    Expression<int>? recordedAtMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (item != null) 'item': item,
      if (done != null) 'done': done,
      if (recordedAtMs != null) 'recorded_at_ms': recordedAtMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SunnahCheckInRowsCompanion copyWith({
    Value<String>? dateKey,
    Value<String>? item,
    Value<bool>? done,
    Value<int>? recordedAtMs,
    Value<int>? rowid,
  }) {
    return SunnahCheckInRowsCompanion(
      dateKey: dateKey ?? this.dateKey,
      item: item ?? this.item,
      done: done ?? this.done,
      recordedAtMs: recordedAtMs ?? this.recordedAtMs,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (item.present) {
      map['item'] = Variable<String>(item.value);
    }
    if (done.present) {
      map['done'] = Variable<bool>(done.value);
    }
    if (recordedAtMs.present) {
      map['recorded_at_ms'] = Variable<int>(recordedAtMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SunnahCheckInRowsCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('item: $item, ')
          ..write('done: $done, ')
          ..write('recordedAtMs: $recordedAtMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$RecordsDatabase extends GeneratedDatabase {
  _$RecordsDatabase(QueryExecutor e) : super(e);
  $RecordsDatabaseManager get managers => $RecordsDatabaseManager(this);
  late final $PrayerRecordRowsTable prayerRecordRows = $PrayerRecordRowsTable(
    this,
  );
  late final $QadaMovementRowsTable qadaMovementRows = $QadaMovementRowsTable(
    this,
  );
  late final $WorshipCheckInRowsTable worshipCheckInRows =
      $WorshipCheckInRowsTable(this);
  late final $WirdStateRowsTable wirdStateRows = $WirdStateRowsTable(this);
  late final $WirdDayRowsTable wirdDayRows = $WirdDayRowsTable(this);
  late final $SunnahCheckInRowsTable sunnahCheckInRows =
      $SunnahCheckInRowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    prayerRecordRows,
    qadaMovementRows,
    worshipCheckInRows,
    wirdStateRows,
    wirdDayRows,
    sunnahCheckInRows,
  ];
}

typedef $$PrayerRecordRowsTableCreateCompanionBuilder =
    PrayerRecordRowsCompanion Function({
      required String dateKey,
      required String prayer,
      Value<bool> prayed,
      required int scheduledAtMs,
      Value<int?> prayedAtMs,
      Value<bool> mosque,
      Value<int> rowid,
    });
typedef $$PrayerRecordRowsTableUpdateCompanionBuilder =
    PrayerRecordRowsCompanion Function({
      Value<String> dateKey,
      Value<String> prayer,
      Value<bool> prayed,
      Value<int> scheduledAtMs,
      Value<int?> prayedAtMs,
      Value<bool> mosque,
      Value<int> rowid,
    });

class $$PrayerRecordRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $PrayerRecordRowsTable> {
  $$PrayerRecordRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get prayed => $composableBuilder(
    column: $table.prayed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledAtMs => $composableBuilder(
    column: $table.scheduledAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get prayedAtMs => $composableBuilder(
    column: $table.prayedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get mosque => $composableBuilder(
    column: $table.mosque,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerRecordRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $PrayerRecordRowsTable> {
  $$PrayerRecordRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get prayed => $composableBuilder(
    column: $table.prayed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledAtMs => $composableBuilder(
    column: $table.scheduledAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get prayedAtMs => $composableBuilder(
    column: $table.prayedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get mosque => $composableBuilder(
    column: $table.mosque,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerRecordRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $PrayerRecordRowsTable> {
  $$PrayerRecordRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get prayer =>
      $composableBuilder(column: $table.prayer, builder: (column) => column);

  GeneratedColumn<bool> get prayed =>
      $composableBuilder(column: $table.prayed, builder: (column) => column);

  GeneratedColumn<int> get scheduledAtMs => $composableBuilder(
    column: $table.scheduledAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get prayedAtMs => $composableBuilder(
    column: $table.prayedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get mosque =>
      $composableBuilder(column: $table.mosque, builder: (column) => column);
}

class $$PrayerRecordRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $PrayerRecordRowsTable,
          PrayerRecordRow,
          $$PrayerRecordRowsTableFilterComposer,
          $$PrayerRecordRowsTableOrderingComposer,
          $$PrayerRecordRowsTableAnnotationComposer,
          $$PrayerRecordRowsTableCreateCompanionBuilder,
          $$PrayerRecordRowsTableUpdateCompanionBuilder,
          (
            PrayerRecordRow,
            BaseReferences<
              _$RecordsDatabase,
              $PrayerRecordRowsTable,
              PrayerRecordRow
            >,
          ),
          PrayerRecordRow,
          PrefetchHooks Function()
        > {
  $$PrayerRecordRowsTableTableManager(
    _$RecordsDatabase db,
    $PrayerRecordRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerRecordRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerRecordRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PrayerRecordRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<String> prayer = const Value.absent(),
                Value<bool> prayed = const Value.absent(),
                Value<int> scheduledAtMs = const Value.absent(),
                Value<int?> prayedAtMs = const Value.absent(),
                Value<bool> mosque = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerRecordRowsCompanion(
                dateKey: dateKey,
                prayer: prayer,
                prayed: prayed,
                scheduledAtMs: scheduledAtMs,
                prayedAtMs: prayedAtMs,
                mosque: mosque,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                required String prayer,
                Value<bool> prayed = const Value.absent(),
                required int scheduledAtMs,
                Value<int?> prayedAtMs = const Value.absent(),
                Value<bool> mosque = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PrayerRecordRowsCompanion.insert(
                dateKey: dateKey,
                prayer: prayer,
                prayed: prayed,
                scheduledAtMs: scheduledAtMs,
                prayedAtMs: prayedAtMs,
                mosque: mosque,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrayerRecordRowsTable, PrayerRecordRow>(table),
                  BaseReferences<
                    _$RecordsDatabase,
                    $PrayerRecordRowsTable,
                    PrayerRecordRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerRecordRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $PrayerRecordRowsTable,
      PrayerRecordRow,
      $$PrayerRecordRowsTableFilterComposer,
      $$PrayerRecordRowsTableOrderingComposer,
      $$PrayerRecordRowsTableAnnotationComposer,
      $$PrayerRecordRowsTableCreateCompanionBuilder,
      $$PrayerRecordRowsTableUpdateCompanionBuilder,
      (
        PrayerRecordRow,
        BaseReferences<
          _$RecordsDatabase,
          $PrayerRecordRowsTable,
          PrayerRecordRow
        >,
      ),
      PrayerRecordRow,
      PrefetchHooks Function()
    >;
typedef $$QadaMovementRowsTableCreateCompanionBuilder =
    QadaMovementRowsCompanion Function({
      Value<int> id,
      required String type,
      required String prayer,
      required int delta,
      required int createdAtMs,
      Value<String?> note,
      Value<String?> originDateKey,
      Value<String?> sourceKey,
    });
typedef $$QadaMovementRowsTableUpdateCompanionBuilder =
    QadaMovementRowsCompanion Function({
      Value<int> id,
      Value<String> type,
      Value<String> prayer,
      Value<int> delta,
      Value<int> createdAtMs,
      Value<String?> note,
      Value<String?> originDateKey,
      Value<String?> sourceKey,
    });

class $$QadaMovementRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $QadaMovementRowsTable> {
  $$QadaMovementRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get delta => $composableBuilder(
    column: $table.delta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get originDateKey => $composableBuilder(
    column: $table.originDateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceKey => $composableBuilder(
    column: $table.sourceKey,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QadaMovementRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $QadaMovementRowsTable> {
  $$QadaMovementRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get delta => $composableBuilder(
    column: $table.delta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get originDateKey => $composableBuilder(
    column: $table.originDateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceKey => $composableBuilder(
    column: $table.sourceKey,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QadaMovementRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $QadaMovementRowsTable> {
  $$QadaMovementRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get prayer =>
      $composableBuilder(column: $table.prayer, builder: (column) => column);

  GeneratedColumn<int> get delta =>
      $composableBuilder(column: $table.delta, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get originDateKey => $composableBuilder(
    column: $table.originDateKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceKey =>
      $composableBuilder(column: $table.sourceKey, builder: (column) => column);
}

class $$QadaMovementRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $QadaMovementRowsTable,
          QadaMovementRow,
          $$QadaMovementRowsTableFilterComposer,
          $$QadaMovementRowsTableOrderingComposer,
          $$QadaMovementRowsTableAnnotationComposer,
          $$QadaMovementRowsTableCreateCompanionBuilder,
          $$QadaMovementRowsTableUpdateCompanionBuilder,
          (
            QadaMovementRow,
            BaseReferences<
              _$RecordsDatabase,
              $QadaMovementRowsTable,
              QadaMovementRow
            >,
          ),
          QadaMovementRow,
          PrefetchHooks Function()
        > {
  $$QadaMovementRowsTableTableManager(
    _$RecordsDatabase db,
    $QadaMovementRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QadaMovementRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QadaMovementRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QadaMovementRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> prayer = const Value.absent(),
                Value<int> delta = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String?> originDateKey = const Value.absent(),
                Value<String?> sourceKey = const Value.absent(),
              }) => QadaMovementRowsCompanion(
                id: id,
                type: type,
                prayer: prayer,
                delta: delta,
                createdAtMs: createdAtMs,
                note: note,
                originDateKey: originDateKey,
                sourceKey: sourceKey,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String type,
                required String prayer,
                required int delta,
                required int createdAtMs,
                Value<String?> note = const Value.absent(),
                Value<String?> originDateKey = const Value.absent(),
                Value<String?> sourceKey = const Value.absent(),
              }) => QadaMovementRowsCompanion.insert(
                id: id,
                type: type,
                prayer: prayer,
                delta: delta,
                createdAtMs: createdAtMs,
                note: note,
                originDateKey: originDateKey,
                sourceKey: sourceKey,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$QadaMovementRowsTable, QadaMovementRow>(table),
                  BaseReferences<
                    _$RecordsDatabase,
                    $QadaMovementRowsTable,
                    QadaMovementRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QadaMovementRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $QadaMovementRowsTable,
      QadaMovementRow,
      $$QadaMovementRowsTableFilterComposer,
      $$QadaMovementRowsTableOrderingComposer,
      $$QadaMovementRowsTableAnnotationComposer,
      $$QadaMovementRowsTableCreateCompanionBuilder,
      $$QadaMovementRowsTableUpdateCompanionBuilder,
      (
        QadaMovementRow,
        BaseReferences<
          _$RecordsDatabase,
          $QadaMovementRowsTable,
          QadaMovementRow
        >,
      ),
      QadaMovementRow,
      PrefetchHooks Function()
    >;
typedef $$WorshipCheckInRowsTableCreateCompanionBuilder =
    WorshipCheckInRowsCompanion Function({
      required String type,
      required String periodKey,
      required String dateKey,
      Value<bool> done,
      required int recordedAtMs,
      Value<int> rowid,
    });
typedef $$WorshipCheckInRowsTableUpdateCompanionBuilder =
    WorshipCheckInRowsCompanion Function({
      Value<String> type,
      Value<String> periodKey,
      Value<String> dateKey,
      Value<bool> done,
      Value<int> recordedAtMs,
      Value<int> rowid,
    });

class $$WorshipCheckInRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $WorshipCheckInRowsTable> {
  $$WorshipCheckInRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WorshipCheckInRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $WorshipCheckInRowsTable> {
  $$WorshipCheckInRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get periodKey => $composableBuilder(
    column: $table.periodKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WorshipCheckInRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $WorshipCheckInRowsTable> {
  $$WorshipCheckInRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get periodKey =>
      $composableBuilder(column: $table.periodKey, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );
}

class $$WorshipCheckInRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $WorshipCheckInRowsTable,
          WorshipCheckInRow,
          $$WorshipCheckInRowsTableFilterComposer,
          $$WorshipCheckInRowsTableOrderingComposer,
          $$WorshipCheckInRowsTableAnnotationComposer,
          $$WorshipCheckInRowsTableCreateCompanionBuilder,
          $$WorshipCheckInRowsTableUpdateCompanionBuilder,
          (
            WorshipCheckInRow,
            BaseReferences<
              _$RecordsDatabase,
              $WorshipCheckInRowsTable,
              WorshipCheckInRow
            >,
          ),
          WorshipCheckInRow,
          PrefetchHooks Function()
        > {
  $$WorshipCheckInRowsTableTableManager(
    _$RecordsDatabase db,
    $WorshipCheckInRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WorshipCheckInRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WorshipCheckInRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WorshipCheckInRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> type = const Value.absent(),
                Value<String> periodKey = const Value.absent(),
                Value<String> dateKey = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WorshipCheckInRowsCompanion(
                type: type,
                periodKey: periodKey,
                dateKey: dateKey,
                done: done,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String type,
                required String periodKey,
                required String dateKey,
                Value<bool> done = const Value.absent(),
                required int recordedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => WorshipCheckInRowsCompanion.insert(
                type: type,
                periodKey: periodKey,
                dateKey: dateKey,
                done: done,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WorshipCheckInRowsTable, WorshipCheckInRow>(
                    table,
                  ),
                  BaseReferences<
                    _$RecordsDatabase,
                    $WorshipCheckInRowsTable,
                    WorshipCheckInRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WorshipCheckInRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $WorshipCheckInRowsTable,
      WorshipCheckInRow,
      $$WorshipCheckInRowsTableFilterComposer,
      $$WorshipCheckInRowsTableOrderingComposer,
      $$WorshipCheckInRowsTableAnnotationComposer,
      $$WorshipCheckInRowsTableCreateCompanionBuilder,
      $$WorshipCheckInRowsTableUpdateCompanionBuilder,
      (
        WorshipCheckInRow,
        BaseReferences<
          _$RecordsDatabase,
          $WorshipCheckInRowsTable,
          WorshipCheckInRow
        >,
      ),
      WorshipCheckInRow,
      PrefetchHooks Function()
    >;
typedef $$WirdStateRowsTableCreateCompanionBuilder =
    WirdStateRowsCompanion Function({
      Value<int> id,
      Value<int> nextPage,
      Value<int> completedKhatmas,
      Value<int?> khatmaStartedAtMs,
    });
typedef $$WirdStateRowsTableUpdateCompanionBuilder =
    WirdStateRowsCompanion Function({
      Value<int> id,
      Value<int> nextPage,
      Value<int> completedKhatmas,
      Value<int?> khatmaStartedAtMs,
    });

class $$WirdStateRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $WirdStateRowsTable> {
  $$WirdStateRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextPage => $composableBuilder(
    column: $table.nextPage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedKhatmas => $composableBuilder(
    column: $table.completedKhatmas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get khatmaStartedAtMs => $composableBuilder(
    column: $table.khatmaStartedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WirdStateRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $WirdStateRowsTable> {
  $$WirdStateRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextPage => $composableBuilder(
    column: $table.nextPage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedKhatmas => $composableBuilder(
    column: $table.completedKhatmas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get khatmaStartedAtMs => $composableBuilder(
    column: $table.khatmaStartedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WirdStateRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $WirdStateRowsTable> {
  $$WirdStateRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get nextPage =>
      $composableBuilder(column: $table.nextPage, builder: (column) => column);

  GeneratedColumn<int> get completedKhatmas => $composableBuilder(
    column: $table.completedKhatmas,
    builder: (column) => column,
  );

  GeneratedColumn<int> get khatmaStartedAtMs => $composableBuilder(
    column: $table.khatmaStartedAtMs,
    builder: (column) => column,
  );
}

class $$WirdStateRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $WirdStateRowsTable,
          WirdStateRow,
          $$WirdStateRowsTableFilterComposer,
          $$WirdStateRowsTableOrderingComposer,
          $$WirdStateRowsTableAnnotationComposer,
          $$WirdStateRowsTableCreateCompanionBuilder,
          $$WirdStateRowsTableUpdateCompanionBuilder,
          (
            WirdStateRow,
            BaseReferences<
              _$RecordsDatabase,
              $WirdStateRowsTable,
              WirdStateRow
            >,
          ),
          WirdStateRow,
          PrefetchHooks Function()
        > {
  $$WirdStateRowsTableTableManager(
    _$RecordsDatabase db,
    $WirdStateRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WirdStateRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WirdStateRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WirdStateRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> nextPage = const Value.absent(),
                Value<int> completedKhatmas = const Value.absent(),
                Value<int?> khatmaStartedAtMs = const Value.absent(),
              }) => WirdStateRowsCompanion(
                id: id,
                nextPage: nextPage,
                completedKhatmas: completedKhatmas,
                khatmaStartedAtMs: khatmaStartedAtMs,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> nextPage = const Value.absent(),
                Value<int> completedKhatmas = const Value.absent(),
                Value<int?> khatmaStartedAtMs = const Value.absent(),
              }) => WirdStateRowsCompanion.insert(
                id: id,
                nextPage: nextPage,
                completedKhatmas: completedKhatmas,
                khatmaStartedAtMs: khatmaStartedAtMs,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WirdStateRowsTable, WirdStateRow>(table),
                  BaseReferences<
                    _$RecordsDatabase,
                    $WirdStateRowsTable,
                    WirdStateRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WirdStateRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $WirdStateRowsTable,
      WirdStateRow,
      $$WirdStateRowsTableFilterComposer,
      $$WirdStateRowsTableOrderingComposer,
      $$WirdStateRowsTableAnnotationComposer,
      $$WirdStateRowsTableCreateCompanionBuilder,
      $$WirdStateRowsTableUpdateCompanionBuilder,
      (
        WirdStateRow,
        BaseReferences<_$RecordsDatabase, $WirdStateRowsTable, WirdStateRow>,
      ),
      WirdStateRow,
      PrefetchHooks Function()
    >;
typedef $$WirdDayRowsTableCreateCompanionBuilder =
    WirdDayRowsCompanion Function({
      required String dateKey,
      Value<int> pages,
      required int recordedAtMs,
      Value<int> rowid,
    });
typedef $$WirdDayRowsTableUpdateCompanionBuilder =
    WirdDayRowsCompanion Function({
      Value<String> dateKey,
      Value<int> pages,
      Value<int> recordedAtMs,
      Value<int> rowid,
    });

class $$WirdDayRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $WirdDayRowsTable> {
  $$WirdDayRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$WirdDayRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $WirdDayRowsTable> {
  $$WirdDayRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pages => $composableBuilder(
    column: $table.pages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$WirdDayRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $WirdDayRowsTable> {
  $$WirdDayRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<int> get pages =>
      $composableBuilder(column: $table.pages, builder: (column) => column);

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );
}

class $$WirdDayRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $WirdDayRowsTable,
          WirdDayRow,
          $$WirdDayRowsTableFilterComposer,
          $$WirdDayRowsTableOrderingComposer,
          $$WirdDayRowsTableAnnotationComposer,
          $$WirdDayRowsTableCreateCompanionBuilder,
          $$WirdDayRowsTableUpdateCompanionBuilder,
          (
            WirdDayRow,
            BaseReferences<_$RecordsDatabase, $WirdDayRowsTable, WirdDayRow>,
          ),
          WirdDayRow,
          PrefetchHooks Function()
        > {
  $$WirdDayRowsTableTableManager(_$RecordsDatabase db, $WirdDayRowsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$WirdDayRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$WirdDayRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$WirdDayRowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<int> pages = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WirdDayRowsCompanion(
                dateKey: dateKey,
                pages: pages,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                Value<int> pages = const Value.absent(),
                required int recordedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => WirdDayRowsCompanion.insert(
                dateKey: dateKey,
                pages: pages,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WirdDayRowsTable, WirdDayRow>(table),
                  BaseReferences<
                    _$RecordsDatabase,
                    $WirdDayRowsTable,
                    WirdDayRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$WirdDayRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $WirdDayRowsTable,
      WirdDayRow,
      $$WirdDayRowsTableFilterComposer,
      $$WirdDayRowsTableOrderingComposer,
      $$WirdDayRowsTableAnnotationComposer,
      $$WirdDayRowsTableCreateCompanionBuilder,
      $$WirdDayRowsTableUpdateCompanionBuilder,
      (
        WirdDayRow,
        BaseReferences<_$RecordsDatabase, $WirdDayRowsTable, WirdDayRow>,
      ),
      WirdDayRow,
      PrefetchHooks Function()
    >;
typedef $$SunnahCheckInRowsTableCreateCompanionBuilder =
    SunnahCheckInRowsCompanion Function({
      required String dateKey,
      required String item,
      Value<bool> done,
      required int recordedAtMs,
      Value<int> rowid,
    });
typedef $$SunnahCheckInRowsTableUpdateCompanionBuilder =
    SunnahCheckInRowsCompanion Function({
      Value<String> dateKey,
      Value<String> item,
      Value<bool> done,
      Value<int> recordedAtMs,
      Value<int> rowid,
    });

class $$SunnahCheckInRowsTableFilterComposer
    extends Composer<_$RecordsDatabase, $SunnahCheckInRowsTable> {
  $$SunnahCheckInRowsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get item => $composableBuilder(
    column: $table.item,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SunnahCheckInRowsTableOrderingComposer
    extends Composer<_$RecordsDatabase, $SunnahCheckInRowsTable> {
  $$SunnahCheckInRowsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get item => $composableBuilder(
    column: $table.item,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get done => $composableBuilder(
    column: $table.done,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SunnahCheckInRowsTableAnnotationComposer
    extends Composer<_$RecordsDatabase, $SunnahCheckInRowsTable> {
  $$SunnahCheckInRowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get item =>
      $composableBuilder(column: $table.item, builder: (column) => column);

  GeneratedColumn<bool> get done =>
      $composableBuilder(column: $table.done, builder: (column) => column);

  GeneratedColumn<int> get recordedAtMs => $composableBuilder(
    column: $table.recordedAtMs,
    builder: (column) => column,
  );
}

class $$SunnahCheckInRowsTableTableManager
    extends
        RootTableManager<
          _$RecordsDatabase,
          $SunnahCheckInRowsTable,
          SunnahCheckInRow,
          $$SunnahCheckInRowsTableFilterComposer,
          $$SunnahCheckInRowsTableOrderingComposer,
          $$SunnahCheckInRowsTableAnnotationComposer,
          $$SunnahCheckInRowsTableCreateCompanionBuilder,
          $$SunnahCheckInRowsTableUpdateCompanionBuilder,
          (
            SunnahCheckInRow,
            BaseReferences<
              _$RecordsDatabase,
              $SunnahCheckInRowsTable,
              SunnahCheckInRow
            >,
          ),
          SunnahCheckInRow,
          PrefetchHooks Function()
        > {
  $$SunnahCheckInRowsTableTableManager(
    _$RecordsDatabase db,
    $SunnahCheckInRowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SunnahCheckInRowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SunnahCheckInRowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SunnahCheckInRowsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<String> item = const Value.absent(),
                Value<bool> done = const Value.absent(),
                Value<int> recordedAtMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SunnahCheckInRowsCompanion(
                dateKey: dateKey,
                item: item,
                done: done,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                required String item,
                Value<bool> done = const Value.absent(),
                required int recordedAtMs,
                Value<int> rowid = const Value.absent(),
              }) => SunnahCheckInRowsCompanion.insert(
                dateKey: dateKey,
                item: item,
                done: done,
                recordedAtMs: recordedAtMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SunnahCheckInRowsTable, SunnahCheckInRow>(table),
                  BaseReferences<
                    _$RecordsDatabase,
                    $SunnahCheckInRowsTable,
                    SunnahCheckInRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SunnahCheckInRowsTableProcessedTableManager =
    ProcessedTableManager<
      _$RecordsDatabase,
      $SunnahCheckInRowsTable,
      SunnahCheckInRow,
      $$SunnahCheckInRowsTableFilterComposer,
      $$SunnahCheckInRowsTableOrderingComposer,
      $$SunnahCheckInRowsTableAnnotationComposer,
      $$SunnahCheckInRowsTableCreateCompanionBuilder,
      $$SunnahCheckInRowsTableUpdateCompanionBuilder,
      (
        SunnahCheckInRow,
        BaseReferences<
          _$RecordsDatabase,
          $SunnahCheckInRowsTable,
          SunnahCheckInRow
        >,
      ),
      SunnahCheckInRow,
      PrefetchHooks Function()
    >;

class $RecordsDatabaseManager {
  final _$RecordsDatabase _db;
  $RecordsDatabaseManager(this._db);
  $$PrayerRecordRowsTableTableManager get prayerRecordRows =>
      $$PrayerRecordRowsTableTableManager(_db, _db.prayerRecordRows);
  $$QadaMovementRowsTableTableManager get qadaMovementRows =>
      $$QadaMovementRowsTableTableManager(_db, _db.qadaMovementRows);
  $$WorshipCheckInRowsTableTableManager get worshipCheckInRows =>
      $$WorshipCheckInRowsTableTableManager(_db, _db.worshipCheckInRows);
  $$WirdStateRowsTableTableManager get wirdStateRows =>
      $$WirdStateRowsTableTableManager(_db, _db.wirdStateRows);
  $$WirdDayRowsTableTableManager get wirdDayRows =>
      $$WirdDayRowsTableTableManager(_db, _db.wirdDayRows);
  $$SunnahCheckInRowsTableTableManager get sunnahCheckInRows =>
      $$SunnahCheckInRowsTableTableManager(_db, _db.sunnahCheckInRows);
}
