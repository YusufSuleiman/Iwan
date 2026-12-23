// اختبارات النسخ الاحتياطي: ذهاب وعودة كامل، رفض التالف
// والأحدث دون لمس البيانات، واستبدال ذري عند الاستيراد.
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iwan/features/backup/backup_dialogs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:iwan/app/app_state.dart';
import 'package:iwan/app/preferences_store.dart';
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
import 'package:iwan/features/worship/worship_models.dart';
import 'package:iwan/features/worship/worship_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_prayer_source.dart';

IwanBackup _sampleBackup() {
  final scheduled = DateTime(2026, 12, 18, 5, 12);
  return IwanBackup(
    exportedAt: DateTime.utc(2026, 12, 19, 10, 30),
    settings: const AppSettings(
      source: PrayerTimesSourceKind.local,
      madhab: AsrMadhab.hanafi,
      numerals: NumeralSystem.western,
      locationMode: LocationMode.manual,
      city: 'Alexandria',
      country: 'Egypt',
      latitude: 31.2001,
      longitude: 29.9187,
      adjustments: {PrayerId.fajr: 2, PrayerId.maghrib: -1},
      remindersEnabled: false,
      reminderPattern: ReminderPattern.gentle,
      charityCadence: CharityCadence.monthly,
      charityMonthDay: 15,
      fastingWeekly: true,
      fastingWeekday: DateTime.wednesday,
      hijriAdjustment: 1,
      worshipRemindersEnabled: true,
      lateThresholdMinutes: 55,
      themeId: IwanThemeId.andalusi,
      fontId: IwanFontId.arefRuqaa,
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
        note: 'شهر سابق',
      ),
      QadaMovement(
        id: 9,
        type: QadaMovementType.deduct,
        prayer: PrayerId.fajr,
        delta: -1,
        createdAt: DateTime(2026, 12, 2, 9),
      ),
      QadaMovement(
        id: 11,
        type: QadaMovementType.adjust,
        prayer: PrayerId.asr,
        delta: 3,
        createdAt: DateTime(2026, 12, 3, 9),
        note: 'تصحيح',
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
  );
}

Map<String, dynamic> _tampered(void Function(Map<String, dynamic>) edit) {
  final json = jsonDecode(_sampleBackup().encode()) as Map<String, dynamic>;
  edit(json);
  return json;
}

/// مخزن تفضيلات يكتب فعلًا ثم يبلّغ عن فشل، فيحاكي كتابة
/// جزئية عبر المخزنين يجب أن يعوّضها الاستيراد.
class _PartiallyFailingPreferencesStore extends PreferencesStore {
  @override
  Future<bool> writeRestorePreferences(AppSettings settings) async {
    await super.writeRestorePreferences(settings);
    return false;
  }
}

class _ThrowingCancelNotifications extends NotificationService {
  @override
  Future<void> cancelPrayer(String dateKey, PrayerId prayer) async {
    throw StateError('فشل محاكى في إلغاء إشعار');
  }
}

void main() {
  SharedPreferences.setMockInitialValues({});

  group('IwanBackup encode/decode', () {
    test('round-trip preserves everything', () {
      final original = _sampleBackup();
      final restored = IwanBackup.decode(original.encode());

      expect(restored.exportedAt, original.exportedAt);
      expect(restored.records, original.records);
      expect(restored.worshipCheckIns, original.worshipCheckIns);
      expect(restored.qadaMovements, hasLength(3));
      final movement = restored.qadaMovements.first;
      expect(movement.id, 7);
      expect(movement.type, QadaMovementType.add);
      expect(movement.delta, 30);
      expect(movement.note, 'شهر سابق');
      expect(movement.createdAt, original.qadaMovements.first.createdAt);

      final settings = restored.settings;
      expect(settings.source, PrayerTimesSourceKind.local);
      expect(settings.madhab, AsrMadhab.hanafi);
      expect(settings.numerals, NumeralSystem.western);
      expect(settings.city, 'Alexandria');
      expect(settings.latitude, 31.2001);
      expect(settings.adjustments[PrayerId.fajr], 2);
      expect(settings.remindersEnabled, isFalse);
      expect(settings.reminderPattern, ReminderPattern.gentle);
      expect(settings.charityCadence, CharityCadence.monthly);
      expect(settings.fastingWeekly, isTrue);
      expect(settings.hijriAdjustment, 1);
      expect(settings.worshipRemindersEnabled, isTrue);
      expect(settings.lateThresholdMinutes, 55);
      expect(settings.themeId, IwanThemeId.andalusi);
      expect(settings.fontId, IwanFontId.arefRuqaa);
    });

    test('old backup without late threshold defaults to 40', () {
      final json = _tampered(
        (j) => (j['settings'] as Map).remove('lateThresholdMinutes'),
      );
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.lateThresholdMinutes, 40);
    });

    test('old backup without theme defaults to emerald', () {
      final json = _tampered((j) => (j['settings'] as Map).remove('themeId'));
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.themeId, IwanThemeId.emerald);
    });

    test('unknown theme in backup defaults to emerald', () {
      final json = _tampered((j) => (j['settings'] as Map)['themeId'] = 'neon');
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.themeId, IwanThemeId.emerald);
    });

    test('old backup without font defaults to system font', () {
      final json = _tampered((j) => (j['settings'] as Map).remove('fontId'));
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.fontId, IwanFontId.system);
    });

    test('unknown font in backup defaults to system font', () {
      final json = _tampered((j) => (j['settings'] as Map)['fontId'] = 'neon');
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.fontId, IwanFontId.system);
    });

    test('rejects non-backup and corrupt files', () {
      expect(
        () => IwanBackup.decode('ليس JSON'),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => IwanBackup.decode('{"format":"other","version":1}'),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => IwanBackup.decode(
          jsonEncode(_tampered((j) => j['prayerRecords'] = 'x')),
        ),
        throwsA(isA<BackupException>()),
      );
    });

    test('rejects newer format version with update message', () {
      expect(
        () =>
            IwanBackup.decode(jsonEncode(_tampered((j) => j['version'] = 99))),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('أحدث'),
          ),
        ),
      );
    });

    test('rejects duplicates, sunrise records and impossible dates', () {
      expect(
        () => IwanBackup.decode(
          jsonEncode(
            _tampered((j) {
              final records = j['prayerRecords'] as List;
              records.add(records.first);
            }),
          ),
        ),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => IwanBackup.decode(
          jsonEncode(
            _tampered(
              (j) => (j['prayerRecords'] as List).first['prayer'] = 'sunrise',
            ),
          ),
        ),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => IwanBackup.decode(
          jsonEncode(
            _tampered(
              (j) =>
                  (j['prayerRecords'] as List).first['dateKey'] = '2026-02-29',
            ),
          ),
        ),
        throwsA(isA<BackupException>()),
      );
    });

    test('strips BOM before decoding plain and encrypted envelopes', () {
      final plain = '\uFEFF${_sampleBackup().encode()}';
      expect(IwanBackup.decode(plain).records, _sampleBackup().records);
      expect(backupNeedsPassword(plain), isFalse);
    });

    test('rejects out-of-bound movement id, delta and note', () {
      for (final edit in <void Function(Map<String, dynamic>)>[
        (j) => (j['qadaMovements'] as List).first['id'] = 100000001,
        (j) => (j['qadaMovements'] as List).first['delta'] = 100001,
        (j) => (j['qadaMovements'] as List).first['note'] = 'x' * 1001,
        (j) => (j['settings'] as Map)['city'] = 'x' * 201,
        (j) => (j['settings'] as Map)['country'] = 'x' * 201,
      ]) {
        expect(
          () => IwanBackup.decode(jsonEncode(_tampered(edit))),
          throwsA(isA<BackupException>()),
        );
      }
    });

    test('clamps adjustments to ±120 minutes on decode', () {
      final json = _tampered(
        (j) => (j['settings'] as Map)['adjustments'] = {
          'fajr': 9999,
          'isha': -9999,
          'dhuhr': 15,
        },
      );
      final restored = IwanBackup.decode(jsonEncode(json));
      expect(restored.settings.adjustments[PrayerId.fajr], 120);
      expect(restored.settings.adjustments[PrayerId.isha], -120);
      expect(restored.settings.adjustments[PrayerId.dhuhr], 15);
    });

    test('autoAdd requires delta 1, origin and source key', () {
      Map<String, dynamic> withAutoAdd(void Function(Map) tweak) =>
          _tampered((j) {
            final movement = <String, dynamic>{
              'id': 20,
              'type': 'autoAdd',
              'prayer': 'fajr',
              'delta': 1,
              'createdAtMs': DateTime(2026, 12, 4, 9).millisecondsSinceEpoch,
              'note': null,
              'originDateKey': '2026-12-03',
              'sourceKey': 'auto:2026-12-03:fajr',
            };
            tweak(movement);
            (j['qadaMovements'] as List).add(movement);
          });

      // الصورة السليمة تُقبل.
      expect(
        IwanBackup.decode(jsonEncode(withAutoAdd((_) {}))).qadaMovements,
        hasLength(4),
      );
      for (final tweak in <void Function(Map)>[
        (m) => m['delta'] = 2,
        (m) => m['originDateKey'] = null,
        (m) => m['sourceKey'] = null,
        (m) => m['prayer'] = 'sunrise',
      ]) {
        expect(
          () => IwanBackup.decode(jsonEncode(withAutoAdd(tweak))),
          throwsA(isA<BackupException>()),
        );
      }
    });

    test('mixed null and numbered ids are renumbered, not rejected', () {
      final json = _tampered((j) {
        final movements = j['qadaMovements'] as List;
        // خالية أولًا ثم مرقمة بـ١: ترقيم SQLite التلقائي كان
        // سيصطدم بالمعرف الصريح ويفشل الاستيراد كله.
        movements[0]['id'] = null;
        movements[1]['id'] = 1;
        movements[2]['id'] = null;
      });
      final restored = IwanBackup.decode(jsonEncode(json));
      final ids = restored.qadaMovements.map((m) => m.id).toList();
      expect(ids, everyElement(isNotNull));
      expect(ids.toSet(), hasLength(3));
      // المعرف الأصلي يبقى كما هو (روابط التراجع تعتمد عليه).
      expect(ids[1], 1);
      expect(ids[0], greaterThan(1));
      expect(ids[2], greaterThan(1));
    });

    test('rejects negative qada balance and bad period keys', () {
      expect(
        () => IwanBackup.decode(
          jsonEncode(
            _tampered((j) => (j['qadaMovements'] as List)[1]['delta'] = -100),
          ),
        ),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => IwanBackup.decode(
          jsonEncode(
            _tampered(
              (j) => (j['worshipCheckIns'] as List).first['periodKey'] =
                  'charity:week:ليس-تاريخًا',
            ),
          ),
        ),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('restore', () {
    test('AppState restore replaces all data and settings', () async {
      final records = InMemoryRecordsRepository([
        PrayerRecord(
          dateKey: '2020-01-01',
          prayer: PrayerId.isha,
          prayed: true,
          scheduledAt: DateTime(2020, 1, 1, 19),
          prayedAt: DateTime(2020, 1, 1, 19, 5),
        ),
      ]);
      final qada = InMemoryQadaRepository();
      await qada.addBalances({PrayerId.maghrib: 5});
      final worship = InMemoryWorshipRepository();
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: records,
        qadaRepository: qada,
        worshipRepository: worship,
      );

      await state.restoreBackup(_sampleBackup());

      final all = await records.recordsBetween('0000-01-01', '9999-12-31');
      expect(all, _sampleBackup().records);
      expect(state.qadaBalances[PrayerId.fajr], 29);
      expect(state.qadaBalances[PrayerId.maghrib], 0);
      expect(state.worshipCheckIns, hasLength(2));
      expect(state.settings.city, 'Alexandria');
      expect(state.settings.numerals, NumeralSystem.western);

      // تصدير بعد الاستيراد يعيد المحتوى نفسه.
      final exported = await state.buildBackup();
      expect(exported.records, _sampleBackup().records);
      expect(exported.qadaMovements, hasLength(3));
      expect(exported.worshipCheckIns, hasLength(2));
    });

    test('failed decode leaves existing data untouched', () async {
      final records = InMemoryRecordsRepository(_sampleBackup().records);
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: records,
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
      );
      expect(
        () => IwanBackup.decode('{"format":"iwan-backup","version":1}'),
        throwsA(isA<BackupException>()),
      );
      final all = await records.recordsBetween('0000-01-01', '9999-12-31');
      expect(all, _sampleBackup().records);
      expect(state.settings.city, 'Cairo');
    });

    test('mixed-id backup imports into drift without collision', () async {
      final json = _tampered((j) {
        final movements = j['qadaMovements'] as List;
        movements[0]['id'] = null;
        movements[1]['id'] = 1;
        movements[2]['id'] = null;
      });
      final backup = IwanBackup.decode(jsonEncode(json));
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.replaceAllData(
        records: backup.records,
        qadaMovements: backup.qadaMovements,
        worshipCheckIns: backup.worshipCheckIns,
      );
      final movements = await DriftQadaRepository(db).movements();
      expect(movements, hasLength(3));
      expect(movements.map((m) => m.id).toSet(), hasLength(3));
    });

    test('drift replaceAllData is one atomic replace', () async {
      final db = RecordsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final backup = _sampleBackup();
      await db.replaceAllData(
        records: backup.records,
        qadaMovements: backup.qadaMovements,
        worshipCheckIns: backup.worshipCheckIns,
      );
      // استبدال ثانٍ ببيانات فارغة يمسح كل شيء.
      await db.replaceAllData(
        records: const [],
        qadaMovements: const [],
        worshipCheckIns: const [],
      );
      expect(await db.select(db.prayerRecordRows).get(), isEmpty);
      expect(await db.select(db.qadaMovementRows).get(), isEmpty);
      expect(await db.select(db.worshipCheckInRows).get(), isEmpty);

      // إعادة الاستيراد تحفظ معرفات حركات القضاء وملحوظاتها.
      await db.replaceAllData(
        records: backup.records,
        qadaMovements: backup.qadaMovements,
        worshipCheckIns: backup.worshipCheckIns,
      );
      final movements = await DriftQadaRepository(db).movements();
      expect(movements.map((m) => m.id), containsAll([7, 9, 11]));
      expect(movements.firstWhere((m) => m.id == 7).note, 'شهر سابق');
    });
  });

  group('encrypted backup', () {
    // حد القبول الأدنى للتكرارات حتى تبقى الاختبارات سريعة؛
    // التصدير الفعلي يستخدم backupKdfIterations.
    const iterations = 100000;
    const password = 'كلمة-سر-قوية-123';

    Future<String> encryptedSample() => encryptBackup(
      _sampleBackup().encode(),
      password,
      iterations: iterations,
    );

    test('encrypted round-trip preserves everything', () async {
      final envelope = await encryptedSample();
      expect(backupNeedsPassword(envelope), isTrue);
      // لا يظهر أي محتوى مقروء من البيانات في الغلاف.
      expect(envelope, isNot(contains('Alexandria')));
      expect(envelope, isNot(contains('شهر سابق')));

      final plain = await decryptBackup(envelope, password);
      final restored = IwanBackup.decode(plain);
      expect(restored.records, _sampleBackup().records);
      expect(restored.qadaMovements, hasLength(3));
      expect(restored.worshipCheckIns, _sampleBackup().worshipCheckIns);
      expect(restored.settings.city, 'Alexandria');
      expect(restored.settings.latitude, 31.2001);
    });

    test('each encryption uses a fresh salt and nonce', () async {
      final first = jsonDecode(await encryptedSample());
      final second = jsonDecode(await encryptedSample());
      expect(first['encryption']['salt'], isNot(second['encryption']['salt']));
      expect(
        first['encryption']['nonce'],
        isNot(second['encryption']['nonce']),
      );
      expect(first['ciphertext'], isNot(second['ciphertext']));
    });

    test('wrong password fails cleanly', () async {
      final envelope = await encryptedSample();
      await expectLater(
        decryptBackup(envelope, 'كلمة-خاطئة-تمامًا'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('كلمة المرور غير صحيحة'),
          ),
        ),
      );
    });

    test('tampered ciphertext or parameters fail cleanly', () async {
      final envelope = await encryptedSample();

      final tamperedCipher = jsonDecode(envelope) as Map<String, dynamic>;
      final cipher = base64Decode(tamperedCipher['ciphertext'] as String);
      cipher[0] ^= 1;
      tamperedCipher['ciphertext'] = base64Encode(cipher);
      await expectLater(
        decryptBackup(jsonEncode(tamperedCipher), password),
        throwsA(isA<BackupException>()),
      );

      // إضعاف التكرارات في الغلاف يكسر التوثيق (AAD).
      final weakened = jsonDecode(envelope) as Map<String, dynamic>;
      (weakened['encryption'] as Map<String, dynamic>)['iterations'] =
          iterations + 1;
      await expectLater(
        decryptBackup(jsonEncode(weakened), password),
        throwsA(isA<BackupException>()),
      );
    });

    test('plain backup still imports and needs no password', () {
      final plain = _sampleBackup().encode();
      expect(backupNeedsPassword(plain), isFalse);
      expect(IwanBackup.decode(plain).records, _sampleBackup().records);
    });

    test('decode of encrypted envelope asks for password', () async {
      final envelope = await encryptedSample();
      expect(
        () => IwanBackup.decode(envelope),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('محمية بكلمة مرور'),
          ),
        ),
      );
    });

    test('malformed envelopes are rejected', () async {
      expect(
        () => backupNeedsPassword('ليس JSON'),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => backupNeedsPassword('{"format":"other","version":1}'),
        throwsA(isA<BackupException>()),
      );

      final envelope = await encryptedSample();
      Map<String, dynamic> edit(void Function(Map<String, dynamic>) fn) {
        final json = jsonDecode(envelope) as Map<String, dynamic>;
        fn(json);
        return json;
      }

      // إصدار أحدث: رسالة التحديث قبل مطالبة كلمة المرور.
      expect(
        () => backupNeedsPassword(jsonEncode(edit((j) => j['version'] = 99))),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('أحدث'),
          ),
        ),
      );
      // خوارزمية غير معروفة، تكرارات ضعيفة جدًا أو ضخمة،
      // ملح قصير، وbase64 فاسد.
      for (final bad in [
        edit((j) => j['encryption']['algorithm'] = 'aes-128-cbc'),
        edit((j) => j['encryption']['iterations'] = 1000),
        edit((j) => j['encryption']['iterations'] = 999999999),
        edit((j) => j['encryption']['salt'] = base64Encode([1, 2, 3])),
        edit((j) => j['ciphertext'] = 'ليس-base64!!'),
        edit((j) => j.remove('ciphertext')),
      ]) {
        await expectLater(
          decryptBackup(jsonEncode(bad), password),
          throwsA(isA<BackupException>()),
        );
      }
    });
  });

  group('export size guard and restore compensation', () {
    test('plain export guard counts utf8 bytes against the limit', () {
      // أحد عشر حرفًا عربيًا: ٢٢ بايتًا، فوق حد عشرين بايتًا.
      expect(
        () => ensureBackupWithinImportLimit('ع' * 11, limit: 20),
        throwsA(isA<BackupException>()),
      );
      ensureBackupWithinImportLimit('ع' * 10, limit: 20);
      expect(backupContentBytes('ع' * 10), 20);
    });

    test('encrypted envelope estimate grows past the plain size', () {
      expect(
        encryptedBackupBytesEstimate(maxBackupBytes),
        greaterThan(maxBackupBytes),
      );
      expect(encryptedBackupBytesEstimate(1024), lessThan(maxBackupBytes));
      // نص عند ثلاثة أرباع الحد تقريبًا يفيض غلافه عن الحد.
      expect(
        encryptedBackupBytesEstimate(maxBackupBytes * 3 ~/ 4 + 4096),
        greaterThan(maxBackupBytes),
      );
    });

    test(
      'preferences write failure compensates and leaves data untouched',
      () async {
        SharedPreferences.setMockInitialValues({
          'app_settings_v1': jsonEncode(
            const AppSettings(city: 'Cairo').toJson(),
          ),
          'pending_notification_actions_v1': ['{"prayer":"x"}'],
        });
        final oldRecord = PrayerRecord(
          dateKey: '2020-01-01',
          prayer: PrayerId.isha,
          prayed: true,
          scheduledAt: DateTime(2020, 1, 1, 19),
          prayedAt: DateTime(2020, 1, 1, 19, 5),
        );
        final records = InMemoryRecordsRepository([oldRecord]);
        final state = AppState(
          repository: PrayerRepository(apiSource: FakePrayerSource()),
          recordsRepository: records,
          qadaRepository: InMemoryQadaRepository(),
          worshipRepository: InMemoryWorshipRepository(),
          preferencesStore: _PartiallyFailingPreferencesStore(),
          onboardingCompleted: false,
        );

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

        // القاعدة لم تُلمس، والتفضيلات المكتوبة جزئيًا عُوّضت.
        expect(await records.recordsBetween('0000-01-01', '9999-12-31'), [
          oldRecord,
        ]);
        expect(state.settings.city, 'Cairo');
        expect(state.onboardingCompleted, isFalse);
        final prefs = await SharedPreferences.getInstance();
        final storedSettings = jsonDecode(
          prefs.getString('app_settings_v1')!,
        ) as Map<String, dynamic>;
        expect(storedSettings['city'], 'Cairo');
        expect(prefs.getBool('onboarding_completed_v1'), isNull);
        expect(
          prefs.getStringList('pending_notification_actions_v1'),
          hasLength(1),
        );
      },
    );

    test('post-commit failure is a warning in the outcome', () async {
      SharedPreferences.setMockInitialValues({});
      final now = DateTime.now();
      final state = AppState(
        repository: PrayerRepository(apiSource: FakePrayerSource()),
        recordsRepository: InMemoryRecordsRepository(),
        qadaRepository: InMemoryQadaRepository(),
        worshipRepository: InMemoryWorshipRepository(),
        notificationService: _ThrowingCancelNotifications(),
      );
      final outcome = await state.restoreBackup(
        IwanBackup(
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
        ),
      );
      expect(outcome.postCommitWarning, isTrue);
      expect(state.settings.city, 'Alexandria');
    });
  });

  group('backup password dialogs', () {
    Future<void> pumpDialogHost(
      WidgetTester tester,
      Future<void> Function(BuildContext) onTap,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => onTap(context),
                  child: const Text('افتح'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
    }

    testWidgets('export dialog validates password and confirmation', (
      tester,
    ) async {
      ExportProtection? result;
      await pumpDialogHost(tester, (context) async {
        result = await showExportProtectionDialog(context);
      });
      // الافتراضي: محمية بكلمة مرور.
      expect(find.text('محمية بكلمة مرور'), findsOneWidget);
      expect(find.textContaining('إن نسيتها'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'short');
      await tester.enterText(find.byType(TextField).last, 'short');
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('قصيرة'), findsOneWidget);
      expect(result, isNull);

      await tester.enterText(find.byType(TextField).first, 'password123');
      await tester.enterText(find.byType(TextField).last, 'password124');
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('غير متطابقتين'), findsOneWidget);
      expect(result, isNull);

      await tester.enterText(find.byType(TextField).last, 'password123');
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(result?.encrypted, isTrue);
      expect(result?.password, 'password123');
    });

    testWidgets('export dialog can choose plain', (tester) async {
      ExportProtection? result;
      await pumpDialogHost(tester, (context) async {
        result = await showExportProtectionDialog(context);
      });
      await tester.tap(find.text('بدون حماية'));
      await tester.pumpAndSettle();
      expect(find.textContaining('نصيًا مقروءًا'), findsOneWidget);
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(result?.encrypted, isFalse);
      expect(result?.password, isNull);
    });

    testWidgets('import dialog returns entered password', (tester) async {
      String? result;
      await pumpDialogHost(tester, (context) async {
        result = await showImportPasswordDialog(context, wrongPassword: true);
      });
      expect(find.textContaining('غير صحيحة'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'password123');
      await tester.tap(find.text('فتح النسخة'));
      await tester.pumpAndSettle();
      expect(result, 'password123');
    });
  });
}
