import '../features/backup/backup.dart';
import '../features/notifications/notification_actions.dart';
import '../features/prayer_times/prayer_models.dart';
import 'repository_bundle.dart';

/// يبني النسخ الاحتياطية ويستبدل البيانات عند الاستيراد.
///
/// يبقى تطبيق الإعدادات وإعادة تحميل الحالة وإلغاء الإشعارات
/// المعروضة مسؤولية [AppState]، لأنها آثار على الواجهة والجدولة.
/// أما قراءة كل المستودعات والاستبدال الذري فهنا.
class BackupCoordinator {
  const BackupCoordinator(this.repositories);

  final RepositoryBundle repositories;

  /// بناء نسخة كاملة؛ إجراءات الإشعارات المنتظرة تُطبَّق أولًا
  /// حتى لا تضيع من النسخة.
  Future<IwanBackup> build(AppSettings settings) async {
    await drainPendingPrayerActions(repositories.records);
    final records = await repositories.records.recordsBetween(
      '0000-01-01',
      '9999-12-31',
    );
    return IwanBackup(
      exportedAt: DateTime.now(),
      settings: settings,
      records: records,
      qadaMovements: await repositories.qada.movements(),
      worshipCheckIns: await repositories.worship.checkIns(),
      wirdState: await repositories.wird.state(),
      wirdEntries: await repositories.wird.entries(),
      sunnahCheckIns: await repositories.sunnah.checkIns(),
    );
  }

  /// استبدال كامل لبيانات المستخدم، لا دمج.
  ///
  /// إجراءات إشعارات قديمة تُطبَّق على البيانات الحالية أولًا ثم
  /// تُمسح حتى لا تُبعث فوق البيانات المستوردة. التحقق الكامل
  /// من النسخة يحدث قبل الوصول هنا.
  Future<void> replaceAll(IwanBackup backup) async {
    await drainPendingPrayerActions(repositories.records);
    final database = repositories.database;
    if (database != null) {
      await database.replaceAllData(
        records: backup.records,
        qadaMovements: backup.qadaMovements,
        worshipCheckIns: backup.worshipCheckIns,
        wirdState: backup.wirdState,
        wirdEntries: backup.wirdEntries,
        sunnahCheckIns: backup.sunnahCheckIns,
      );
    } else {
      await repositories.records.replaceAll(backup.records);
      await repositories.qada.replaceAll(backup.qadaMovements);
      await repositories.worship.replaceAll(backup.worshipCheckIns);
      await repositories.wird.replaceAll(backup.wirdState, backup.wirdEntries);
      await repositories.sunnah.replaceAll(backup.sunnahCheckIns);
    }
  }
}
