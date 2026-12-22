import '../features/qada/qada_repository.dart';
import '../features/records/records_database.dart';
import '../features/records/records_repository.dart';
import '../features/sunnah/sunnah_repository.dart';
import '../features/worship/wird_repository.dart';
import '../features/worship/worship_repository.dart';

/// مجموعة مستودعات البيانات التي تستخدمها حالة التطبيق.
///
/// في التشغيل الحقيقي تشترك كلها في قاعدة Drift واحدة، وهو ما
/// يتيح استيراد النسخة الاحتياطية ذريًا. عند حقن أي مستودع في
/// الاختبارات تصبح غير المحقونة ذاكرية حتى لا تلمس الاختبارات
/// قاعدة حقيقية على القرص.
class RepositoryBundle {
  RepositoryBundle({
    RecordsRepository? records,
    QadaRepository? qada,
    WorshipRepository? worship,
    WirdRepository? wird,
    SunnahRepository? sunnah,
  }) {
    if (records == null &&
        qada == null &&
        worship == null &&
        wird == null &&
        sunnah == null) {
      final sharedDatabase = RecordsDatabase();
      database = sharedDatabase;
      this.records = DriftRecordsRepository(sharedDatabase);
      this.qada = DriftQadaRepository(sharedDatabase);
      this.worship = DriftWorshipRepository(sharedDatabase);
      this.wird = DriftWirdRepository(sharedDatabase);
      this.sunnah = DriftSunnahRepository(sharedDatabase);
    } else {
      database = null;
      this.records = records ?? InMemoryRecordsRepository();
      this.qada = qada ?? InMemoryQadaRepository();
      this.worship = worship ?? InMemoryWorshipRepository();
      this.wird = wird ?? InMemoryWirdRepository();
      this.sunnah = sunnah ?? InMemorySunnahRepository();
    }
  }

  /// قاعدة البيانات المشتركة في التشغيل الحقيقي؛ null مع الحقن.
  late final RecordsDatabase? database;
  late final RecordsRepository records;
  late final QadaRepository qada;
  late final WorshipRepository worship;
  late final WirdRepository wird;
  late final SunnahRepository sunnah;

  /// هل توجد أي بيانات مستخدم محفوظة؟
  ///
  /// يستخدم لحسم إعداد أول تشغيل للمستخدمين القائمين قبل وجوده.
  /// تعذّر الفحص يعني معاملة التشغيل كأول تشغيل.
  Future<bool> hasExistingData() async {
    try {
      final allRecords = await records.recordsBetween(
        '0000-01-01',
        '9999-12-31',
      );
      if (allRecords.isNotEmpty) return true;
      if ((await qada.movements()).isNotEmpty) return true;
      if ((await worship.checkIns()).isNotEmpty) return true;
      if ((await wird.entries()).isNotEmpty) return true;
      if ((await sunnah.checkIns()).isNotEmpty) return true;
    } catch (_) {
      // تعذّر الفحص: الأقرب أنه تشغيل أول.
    }
    return false;
  }
}
