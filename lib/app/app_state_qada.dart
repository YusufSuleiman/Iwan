part of 'app_state.dart';

/// عمليات قضاء الفوائت في حالة التطبيق.
///
/// امتداد على [AppState] حتى تبقى الواجهة العامة واحدة، بينما
/// يعيش كل مجال في ملفه. لا حالة جديدة هنا؛ الحقول في الحالة.
extension AppStateQada on AppState {
  /// حركات القضاء، الأحدث أولًا.
  List<QadaMovement> get qadaMovements => _qadaMovements;

  /// أرصدة القضاء المشتقة من سجل الحركة.
  QadaBalances get qadaBalances => QadaBalances.fromMovements(_qadaMovements);

  Future<void> loadQada() async {
    try {
      _qadaMovements = await _repositories.qada.movements();
    } catch (_) {
      _qadaMovements = const [];
    }
    _notifyListeners();
  }

  Future<void> addQadaBalances(
    Map<PrayerId, int> amounts, {
    String? note,
  }) async {
    await _repositories.qada.addBalances(amounts, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  /// خصم صلاة قضاء؛ يعيد الحركة للتراجع.
  /// يرمي [QadaBalanceException] إن كان الرصيد صفرًا.
  Future<QadaMovement> deductQada(PrayerId prayer) async {
    final movement = await _repositories.qada.deduct(prayer);
    await loadQada();
    await rescheduleReminders();
    return movement;
  }

  Future<void> adjustQada(PrayerId prayer, int delta, {String? note}) async {
    await _repositories.qada.adjust(prayer, delta, note: note);
    await loadQada();
    await rescheduleReminders();
  }

  Future<void> deleteQadaMovement(int id) async {
    await _repositories.qada.deleteMovement(id);
    await loadQada();
    await rescheduleReminders();
  }
}
