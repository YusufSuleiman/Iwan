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

abstract class _$RecordsDatabase extends GeneratedDatabase {
  _$RecordsDatabase(QueryExecutor e) : super(e);
  $RecordsDatabaseManager get managers => $RecordsDatabaseManager(this);
  late final $PrayerRecordRowsTable prayerRecordRows = $PrayerRecordRowsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [prayerRecordRows];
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

class $RecordsDatabaseManager {
  final _$RecordsDatabase _db;
  $RecordsDatabaseManager(this._db);
  $$PrayerRecordRowsTableTableManager get prayerRecordRows =>
      $$PrayerRecordRowsTableTableManager(_db, _db.prayerRecordRows);
}
