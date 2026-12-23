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

  /// هل يستبدل [replaceData] البيانات في معاملة واحدة؟
  /// في التشغيل الحقيقي نعم (قاعدة Drift مشتركة)، ففشله
  /// يعني تراجعًا كاملًا لا يحتاج تعويضًا. مع مستودعات محقونة
  /// الاستبدال متسلسل، وفشله في المنتصف يحتاج استرجاع لقطة.
  bool get replacesAtomically => repositories.database != null;

  /// بناء نسخة كاملة من البيانات الحالية.
  ///
  /// عند التصدير ([drainPending] مفعّلة) تُطبَّق إجراءات
  /// الإشعارات المنتظرة أولًا حتى لا تضيع من النسخة. أما لقطة
  /// ما قبل الاستيراد فتُبنى دون تطبيقها: القائمة تُحفظ
  /// وتُسترجع كما هي عند فشل الاستيراد، وتُمسح عند نجاحه،
  /// فلا تُطبَّق على بيانات قديمة ستُستبدل ولا تُبعث فوق
  /// البيانات المستوردة.
  Future<IwanBackup> build(
    AppSettings settings, {
    bool drainPending = true,
  }) async {
    if (drainPending) {
      await drainPendingPrayerActions(repositories.records);
    }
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

  /// استبدال كامل لبيانات المستخدم، لا دمج، ودون أي أثر
  /// جانبي آخر: لا تطبيق لإجراءات منتظرة ولا مسّ للإعدادات.
  /// التحقق الكامل من النسخة ولقطة التعويض وترتيب الكتابة
  /// عبر المخزنين مسؤولية المستدعي.
  Future<void> replaceData(IwanBackup backup) async {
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
