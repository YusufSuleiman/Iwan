import '../shared/app_log.dart';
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
  /// كل مستودع يُفحص وحده: خطأ واحد لا يوقف الفحص كله فيُعامل
  /// مستخدم قائم كأول تشغيل، ولا يُحسم «لا بيانات» إلا بعد
  /// فحص الجميع.
  Future<bool> hasExistingData() async {
    Future<bool> check(String what, Future<bool> Function() probe) async {
      try {
        return await probe();
      } catch (e, stack) {
        logAppError('فحص البيانات الموجودة ($what)', e, stack);
        return false;
      }
    }

    if (await check(
      'سجلات الصلاة',
      () async =>
          (await records.recordsBetween('0000-01-01', '9999-12-31')).isNotEmpty,
    )) {
      return true;
    }
    if (await check(
      'القضاء',
      () async => (await qada.movements()).isNotEmpty,
    )) {
      return true;
    }
    if (await check(
      'العبادات',
      () async => (await worship.checkIns()).isNotEmpty,
    )) {
      return true;
    }
    // الورد: سجل أيامه وحالته معًا؛ موضع متقدم أو ختمة متمة
    // بيانات قائمة حتى لو لم يُسجَّل يوم بعد.
    if (await check('الورد', () async {
      if ((await wird.entries()).isNotEmpty) return true;
      final state = await wird.state();
      return state.nextPage > 1 ||
          state.completedKhatmas > 0 ||
          state.khatmaStartedAt != null;
    })) {
      return true;
    }
    if (await check(
      'السنن',
      () async => (await sunnah.checkIns()).isNotEmpty,
    )) {
      return true;
    }
    return false;
  }
}
