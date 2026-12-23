// اختبارات انحدار لذرية استيراد النسخة الاحتياطية وحد حجم
// التصدير والتحقق الدلالي من قيم متناقضة داخل نسخة معدّلة.
// كل اختبار هنا يستخدم واجهات موجودة أصلًا، فيفشل على السلوك
// القديم وينجح بعد الإصلاح.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/features/backup/backup.dart';
import 'package:iwan/features/backup/backup_crypto.dart';
import 'package:iwan/features/notifications/notification_service.dart';
import 'package:iwan/features/prayer_times/prayer_models.dart';
import 'package:iwan/features/prayer_times/prayer_repository.dart';
import 'package:iwan/features/qada/qada_models.dart';
import 'package:iwan/features/qada/qada_repository.dart';
import 'package:iwan/features/records/prayer_record.dart';
import 'package:iwan/features/records/records_database.dart';
import 'package:iwan/features/records/records_repository.dart';
import 'package:iwan/features/sunnah/sunnah_models.dart';
import 'package:iwan/features/sunnah/sunnah_repository.dart';
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

/// نسخة سليمة بتاريخ تصدير ثابت؛ كل قيمها متسقة معه.
IwanBackup _sampleBackup() {
  final scheduled = DateTime(2026, 12, 18, 5, 12);
  return IwanBackup(
    exportedAt: DateTime.utc(2026, 12, 19, 10, 30),
    settings: const AppSettings(
      city: 'Alexandria',
      country: 'Egypt',
      latitude: 31.2001,
      longitude: 29.9187,
    ),
    records: [
      PrayerRecord(
        dateKey: '2026-12-18',
        prayer: PrayerId.fajr,
        prayed: true,
        scheduledAt: scheduled,
        prayedAt: scheduled.add(const Duration(minutes: 25)),
        mosque: true,
      ),
      PrayerRecord(
        dateKey: '2026-12-18',
        prayer: PrayerId.dhuhr,
        prayed: false,
        scheduledAt: DateTime(2026, 12, 18, 11, 52),
      ),
    ],
    qadaMovements: [
      QadaMovement(
        id: 7,
        type: QadaMovementType.add,
        prayer: PrayerId.fajr,
        delta: 30,
        createdAt: DateTime(2026, 12, 1, 9),
      ),
      QadaMovement(
        id: 9,
        type: QadaMovementType.deduct,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 2, 9),
      ),
    ],
    worshipCheckIns: [
      WorshipCheckIn(
        type: WorshipType.charity,
        periodKey: 'charity:week:2026-12-14',
        dateKey: '2026-12-18',
        done: true,
        recordedAt: DateTime(2026, 12, 18, 20),
      ),
      WorshipCheckIn(
        type: WorshipType.fasting,
        periodKey: 'fasting:day:2026-12-17',
        dateKey: '2026-12-17',
        done: false,
        recordedAt: DateTime(2026, 12, 17, 21),
      ),
    ],
    sunnahCheckIns: [
      SunnahCheckIn(
        dateKey: '2026-12-18',
        item: SunnahItem.witr,
        done: true,
        recordedAt: DateTime(2026, 12, 18, 21),
      ),
    ],
  );
}

Map<String, dynamic> _tampered(void Function(Map<String, dynamic>) edit) {
  final json = jsonDecode(_sampleBackup().encode()) as Map<String, dynamic>;
  edit(json);
  return json;
}

void _expectRejected(Map<String, dynamic> json) {
  expect(
    () => IwanBackup.decode(jsonEncode(json)),
    throwsA(isA<BackupException>()),
  );
}

int _ms(DateTime moment) => moment.millisecondsSinceEpoch;

/// مستودع سنن يفشل عند استيراد تسجيلات غير فارغة فقط، فيحاكي
/// فشلًا في منتصف الاستبدال بعد نجاح بقية المستودعات؛ أما
/// استرجاع اللقطة القديمة (فارغة هنا) فينجح.
class _FailingSunnahRepository extends InMemorySunnahRepository {
  @override
  Future<void> replaceAll(List<SunnahCheckIn> checkIns) async {
    if (checkIns.isNotEmpty) throw StateError('فشل محاكى في الاستبدال');
    return super.replaceAll(checkIns);
  }
}

class _ThrowingCancelNotifications extends NotificationService {
  @override
  Future<void> cancelPrayer(String dateKey, PrayerId prayer) async {
    throw StateError('فشل محاكى في إلغاء إشعار');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('semantic validation of tampered backups', () {
    test('rejects export date far in the future or distant past', () {
      _expectRejected(
        _tampered(
          (j) => j['exportedAt'] = DateTime.now()
              .add(const Duration(days: 30))
              .toUtc()
              .toIso8601String(),
        ),
      );
      _expectRejected(
        _tampered((j) => j['exportedAt'] = '1990-01-01T00:00:00.000Z'),
      );
    });

    test('rejects record dated after the export', () {
      _expectRejected(
        _tampered((j) {
          final record = (j['prayerRecords'] as List).first;
          record['dateKey'] = '2026-12-25';
          record['scheduledAtMs'] = _ms(DateTime(2026, 12, 25, 5, 12));
          record['prayedAtMs'] = _ms(DateTime(2026, 12, 25, 5, 37));
        }),
      );
    });

    test('rejects record moments far from its date key', () {
      _expectRejected(
        _tampered(
          (j) => (j['prayerRecords'] as List).first['scheduledAtMs'] = _ms(
            DateTime(2026, 12, 10, 5, 12),
          ),
        ),
      );
      _expectRejected(
        _tampered(
          (j) => (j['prayerRecords'] as List).first['prayedAtMs'] = _ms(
            DateTime(2026, 12, 10, 5, 37),
          ),
        ),
      );
    });

    test('rejects not-prayed record carrying prayed-at or mosque', () {
      _expectRejected(
        _tampered(
          (j) => (j['prayerRecords'] as List)[1]['prayedAtMs'] = _ms(
            DateTime(2026, 12, 18, 12),
          ),
        ),
      );
      _expectRejected(
        _tampered((j) => (j['prayerRecords'] as List)[1]['mosque'] = true),
      );
    });

    test('rejects movement created after the export', () {
      _expectRejected(
        _tampered(
          (j) => (j['qadaMovements'] as List).first['createdAtMs'] = _ms(
            DateTime(2026, 12, 25, 9),
          ),
        ),
      );
    });

    test('rejects deduct other than one and origin on manual movements', () {
      _expectRejected(
        _tampered((j) => (j['qadaMovements'] as List)[1]['delta'] = -5),
      );
      _expectRejected(
        _tampered((j) {
          final movement = (j['qadaMovements'] as List).first;
          movement['originDateKey'] = '2026-12-01';
          movement['sourceKey'] = 'auto:2026-12-01:fajr';
        }),
      );
    });

    Map<String, dynamic> withMovement(Map<String, dynamic> movement) =>
        _tampered((j) => (j['qadaMovements'] as List).add(movement));

    Map<String, dynamic> autoAdd({
      int id = 20,
      String prayer = 'fajr',
      String origin = '2026-12-03',
      String? sourceKey = 'auto:2026-12-03:fajr',
      DateTime? createdAt,
    }) => {
      'id': id,
      'type': 'autoAdd',
      'prayer': prayer,
      'delta': 1,
      'createdAtMs': _ms(createdAt ?? DateTime(2026, 12, 4, 9)),
      'note': null,
      'originDateKey': origin,
      'sourceKey': sourceKey,
    };

    test('rejects autoAdd whose source key mismatches origin or prayer', () {
      _expectRejected(
        withMovement(autoAdd(sourceKey: 'auto:2026-12-03:dhuhr')),
      );
      _expectRejected(withMovement(autoAdd(sourceKey: 'auto:2026-12-02:fajr')));
      _expectRejected(withMovement(autoAdd(sourceKey: 'anything')));
      _expectRejected(
        withMovement(autoAdd(sourceKey: 'auto:2026-12-03:fajr:readd:0')),
      );
      // إعادة إضافة بلا إضافات سابقة كافية تحملها.
      _expectRejected(
        withMovement(autoAdd(sourceKey: 'auto:2026-12-03:fajr:readd:3')),
      );
      // أصل بعد لحظة إنشاء الحركة نفسها.
      _expectRejected(
        withMovement(
          autoAdd(
            origin: '2026-12-10',
            sourceKey: 'auto:2026-12-10:fajr',
            createdAt: DateTime(2026, 12, 4, 9),
          ),
        ),
      );
    });

    test('rejects undo that does not reference a matching autoAdd', () {
      Map<String, dynamic> undo(String sourceKey, {String prayer = 'fajr'}) => {
        'id': 21,
        'type': 'adjust',
        'prayer': prayer,
        'delta': -1,
        'createdAtMs': _ms(DateTime(2026, 12, 5, 9)),
        'note': null,
        'originDateKey': '2026-12-03',
        'sourceKey': sourceKey,
      };
      // لا إضافة تلقائية أصلًا في النسخة.
      _expectRejected(withMovement(undo('auto:2026-12-03:fajr:undo:20')));
      // إضافة موجودة لكن التراجع يشير لمعرف آخر.
      _expectRejected(
        _tampered((j) {
          (j['qadaMovements'] as List)
            ..add(autoAdd())
            ..add(undo('auto:2026-12-03:fajr:undo:999'));
        }),
      );
      // تراجع بصلاة مختلفة عن الإضافة.
      _expectRejected(
        _tampered((j) {
          (j['qadaMovements'] as List)
            ..add(autoAdd())
            ..add(undo('auto:2026-12-03:fajr:undo:20', prayer: 'dhuhr'));
        }),
      );
      // تراجعان عن الإضافة نفسها.
      _expectRejected(
        _tampered((j) {
          final second = undo('auto:2026-12-03:fajr:undo:20')..['id'] = 22;
          (j['qadaMovements'] as List)
            ..add(autoAdd())
            ..add(undo('auto:2026-12-03:fajr:undo:20'))
            ..add(second);
        }),
      );
    });

    test('accepts a consistent autoAdd, undo and readd sequence', () {
      final json = _tampered((j) {
        (j['qadaMovements'] as List)
          ..add(autoAdd())
          ..add({
            'id': 21,
            'type': 'adjust',
            'prayer': 'fajr',
            'delta': -1,
            'createdAtMs': _ms(DateTime(2026, 12, 5, 9)),
            'note': null,
            'originDateKey': '2026-12-03',
            'sourceKey': 'auto:2026-12-03:fajr:undo:20',
          })
          ..add(
            autoAdd(
              id: 22,
              sourceKey: 'auto:2026-12-03:fajr:readd:1',
              createdAt: DateTime(2026, 12, 6, 9),
            ),
          );
      });
      expect(IwanBackup.decode(jsonEncode(json)).qadaMovements, hasLength(5));
    });

    test('accepts autoAdd with an old origin marked explicitly later', () {
      final json = withMovement(
        autoAdd(
          origin: '2010-05-01',
          sourceKey: 'auto:2010-05-01:fajr',
          createdAt: DateTime(2026, 12, 4, 9),
        ),
      );
      expect(IwanBackup.decode(jsonEncode(json)).qadaMovements, hasLength(3));
    });

    test('rejects worship check-ins inconsistent with their period', () {
      // مفتاح أسبوع صدقة لا يبدأ الاثنين.
      _expectRejected(
        _tampered(
          (j) => (j['worshipCheckIns'] as List).first['periodKey'] =
              'charity:week:2026-12-15',
        ),
      );
      // يوم التسجيل خارج فترة الصدقة بأسابيع.
      _expectRejected(
        _tampered((j) {
          final checkIn = (j['worshipCheckIns'] as List).first;
          checkIn['dateKey'] = '2026-11-02';
          checkIn['recordedAtMs'] = _ms(DateTime(2026, 11, 2, 20));
        }),
      );
      // صيام مفتاح فترته لا يطابق يومه.
      _expectRejected(
        _tampered((j) {
          final checkIn = (j['worshipCheckIns'] as List)[1];
          checkIn['dateKey'] = '2026-12-18';
          checkIn['recordedAtMs'] = _ms(DateTime(2026, 12, 18, 21));
        }),
      );
      // لحظة تسجيل بعيدة عن يوم التسجيل.
      _expectRejected(
        _tampered(
          (j) => (j['worshipCheckIns'] as List).first['recordedAtMs'] = _ms(
            DateTime(2026, 11, 18, 20),
          ),
        ),
      );
    });

    test('rejects wird and sunnah entries far from their recorded day', () {
      _expectRejected(
        _tampered((j) {
          j['wird'] = {
            'nextPage': 10,
            'completedKhatmas': 0,
            'khatmaStartedAtMs': null,
            'entries': [
              {
                'dateKey': '2026-12-18',
                'pages': 5,
                'recordedAtMs': _ms(DateTime(2026, 11, 1, 20)),
              },
            ],
          };
        }),
      );
      _expectRejected(
        _tampered(
          (j) => (j['sunnahCheckIns'] as List).first['recordedAtMs'] = _ms(
            DateTime(2026, 11, 18, 21),
          ),
        ),
      );
      _expectRejected(
        _tampered((j) {
          final checkIn = (j['sunnahCheckIns'] as List).first;
          checkIn['dateKey'] = '2026-12-25';
          checkIn['recordedAtMs'] = _ms(DateTime(2026, 12, 25, 21));
        }),
      );
    });

    test('rejects half a coordinate pair in settings', () {
      _expectRejected(
        _tampered((j) => (j['settings'] as Map)['longitude'] = null),
      );
      _expectRejected(
        _tampered((j) => (j['settings'] as Map)['latitude'] = null),
      );
    });

    test('accepts tonight isha scheduled after the export moment', () {
      final json = _tampered((j) {
        (j['prayerRecords'] as List).add({
          'dateKey': '2026-12-19',
          'prayer': 'isha',
          'prayed': false,
          'scheduledAtMs': _ms(DateTime(2026, 12, 19, 19, 30)),
          'prayedAtMs': null,
          'mosque': false,
        });
      });
      expect(IwanBackup.decode(jsonEncode(json)).records, hasLength(3));
    });
  });

  group('export size limit', () {
    test('import size limit counts utf8 bytes, not characters', () {
      // حروف عربية: البايتات ضعف عدد الحروف، فالملف فوق الحد
      // بالبايتات ودونه بعدّ الحروف.
      final raw = 'ع' * (maxBackupBytes ~/ 2 + 10);
      expect(
        () => IwanBackup.decode(raw),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('كبير'),
          ),
        ),
      );
    });

    test(
      'encrypted export refuses plaintext that cannot fit the limit',
      () async {
        // نص عادي ضمن الحد، لكن غلافه المشفر (base64) يتجاوزه.
        final plain = 'x' * (maxBackupBytes * 3 ~/ 4 + 4096);
        await expectLater(
          encryptBackup(plain, 'password123', iterations: 100000),
          throwsA(isA<BackupException>()),
        );
      },
    );
  });

  group('restore atomicity', () {
    late InMemoryRecordsRepository records;
    late InMemoryQadaRepository qada;
    late InMemoryWorshipRepository worship;
    late _FailingSunnahRepository sunnah;
    late AppState state;

    final oldRecord = PrayerRecord(
      dateKey: '2020-01-01',
      prayer: PrayerId.isha,
      prayed: true,
      scheduledAt: DateTime(2020, 1, 1, 19),
      prayedAt: DateTime(2020, 1, 1, 19, 5),
    );

    Future<void> seedState({
      NotificationService? notifications,
      bool onboardingCompleted = true,
    }) async {
      SharedPreferences.setMockInitialValues({
        'app_settings_v1': jsonEncode(
          const AppSettings(city: 'Cairo').toJson(),
        ),
        'pending_notification_actions_v1': [
          jsonEncode({
            'dateKey': '2026-12-18',
            'prayer': 'maghrib',
            'scheduledAtMs': _ms(DateTime(2026, 12, 18, 17)),
            'mosque': false,
            'atMs': _ms(DateTime(2026, 12, 18, 17, 5)),
          }),
        ],
      });
      records = InMemoryRecordsRepository([oldRecord]);
      qada = InMemoryQadaRepository();
      await qada.addBalances({PrayerId.maghrib: 5});
      worship = InMemoryWorshipRepository();
      sunnah = _FailingSunnahRepository();
      state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: records,
        qadaRepository: qada,
        worshipRepository: worship,
        sunnahRepository: sunnah,
        notificationService: notifications,
        onboardingCompleted: onboardingCompleted,
      );
    }

    test(
      'failure mid-replace restores old data, settings and pending queue',
      () async {
        await seedState(onboardingCompleted: false);

        await expectLater(
          state.restoreBackup(_sampleBackup()),
          throwsA(
            isA<BackupException>().having(
              (e) => e.message,
              'message',
              contains('لم تتغير بياناتك'),
            ),
          ),
        );

        // لا حالة نصف مستوردة: كل المخازن على حالها القديم.
        expect(await records.recordsBetween('0000-01-01', '9999-12-31'), [
          oldRecord,
        ]);
        expect(
          QadaBalances.fromMovements(await qada.movements())[PrayerId.maghrib],
          5,
        );
        expect(await worship.checkIns(), isEmpty);
        expect(await sunnah.checkIns(), isEmpty);
        expect(state.settings.city, 'Cairo');
        expect(state.onboardingCompleted, isFalse);

        final prefs = await SharedPreferences.getInstance();
        final storedSettings = jsonDecode(
          prefs.getString('app_settings_v1')!,
        ) as Map<String, dynamic>;
        expect(storedSettings['city'], 'Cairo');
        expect(prefs.getBool('onboarding_completed_v1'), isNull);
        // إجراء الإشعار المنتظر لم يُطبَّق ولم يُمسح: يبقى لبياناته.
        expect(
          prefs.getStringList('pending_notification_actions_v1'),
          hasLength(1),
        );
      },
    );

    test('post-commit notification failure does not fail the import', () async {
      await seedState(notifications: _ThrowingCancelNotifications());
      // سجل اليوم مؤدّى في النسخة حتى يُستدعى إلغاء الإشعار فعلًا.
      final now = DateTime.now();
      final backup = IwanBackup(
        exportedAt: now,
        settings: const AppSettings(city: 'Alexandria'),
        records: [
          PrayerRecord(
            dateKey: dateKeyOf(now),
            prayer: PrayerId.fajr,
            prayed: true,
            scheduledAt: DateTime(now.year, now.month, now.day, 5),
            prayedAt: DateTime(now.year, now.month, now.day, 5, 10),
          ),
        ],
        qadaMovements: const [],
        worshipCheckIns: const [],
      );

      // الاستيراد تمّ فعلًا، فلا يجوز أن يبدو فاشلًا.
      await state.restoreBackup(backup);
      expect(
        await records.recordsBetween('0000-01-01', '9999-12-31'),
        backup.records,
      );
      expect(state.settings.city, 'Alexandria');
    });

    test('programmatically built inconsistent backup is rejected', () async {
      await seedState();
      // نسخة لم تمر بفكّ ملف: خصم بخمسة لا ينتجه التطبيق.
      final tampered = IwanBackup(
        exportedAt: DateTime.utc(2026, 12, 19, 10, 30),
        settings: const AppSettings(city: 'Alexandria'),
        records: const [],
        qadaMovements: [
          QadaMovement(
            id: 7,
            type: QadaMovementType.add,
            prayer: PrayerId.fajr,
            delta: 30,
            createdAt: DateTime(2026, 12, 1, 9),
          ),
          QadaMovement(
            id: 9,
            type: QadaMovementType.deduct,
            prayer: PrayerId.fajr,
            delta: -5,
            createdAt: DateTime(2026, 12, 2, 9),
          ),
        ],
        worshipCheckIns: const [],
      );

      await expectLater(
        state.restoreBackup(tampered),
        throwsA(isA<BackupException>()),
      );
      expect(await records.recordsBetween('0000-01-01', '9999-12-31'), [
        oldRecord,
      ]);
      expect(state.settings.city, 'Cairo');
    });

    test('drift replace rolls back whole transaction on failure', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.replaceAllData(
        records: [oldRecord],
        qadaMovements: const [],
        worshipCheckIns: const [],
      );
      // سجلان بالمفتاح نفسه: يفشل الإدخال في منتصف المعاملة
      // بعد حذف الجداول، فالتراجع وحده يبقي البيانات القديمة.
      final duplicate = PrayerRecord(
        dateKey: '2026-12-18',
        prayer: PrayerId.fajr,
        prayed: true,
        scheduledAt: DateTime(2026, 12, 18, 5),
        prayedAt: DateTime(2026, 12, 18, 5, 10),
      );
      await expectLater(
        db.replaceAllData(
          records: [duplicate, duplicate],
          qadaMovements: const [],
          worshipCheckIns: const [],
        ),
        throwsA(anything),
      );
      final rows = await db.select(db.prayerRecordRows).get();
      expect(rows, hasLength(1));
      expect(rows.single.dateKey, '2020-01-01');
    });

    test('successful restore clears pending actions of the old data', () async {
      await seedState();
      // نسخة بلا سنن حتى لا يفشل مستودع السنن المحاكى.
      final backup = IwanBackup(
        exportedAt: DateTime.utc(2026, 12, 19, 10, 30),
        settings: const AppSettings(city: 'Alexandria'),
        records: _sampleBackup().records,
        qadaMovements: const [],
        worshipCheckIns: const [],
      );

      await state.restoreBackup(backup);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('pending_notification_actions_v1'), isNull);
      // إجراء الانتظار لم يُبعث فوق البيانات المستوردة.
      final all = await records.recordsBetween('0000-01-01', '9999-12-31');
      expect(all.where((r) => r.prayer == PrayerId.maghrib), isEmpty);
      final storedSettings = jsonDecode(
        prefs.getString('app_settings_v1')!,
      ) as Map<String, dynamic>;
      expect(storedSettings['city'], 'Alexandria');
    });
  });
}
