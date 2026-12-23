// شاشة قضاء الفوائت: المتبقي لكل صلاة، إضافة بمعاينة واضحة،
// خصم سريع مع تراجع، تعديل يدوي بسبب، وسجل حركة كامل.
// اللغة هادئة ومشجعة، والاقتراح تنظيمي فقط لا فتوى.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';
import 'qada_models.dart';
import 'qada_repository.dart';

part 'widgets/qada_summary.dart';
part 'widgets/qada_list_tiles.dart';
part 'widgets/add_balance_sheet.dart';
part 'widgets/adjust_dialog.dart';

class QadaScreen extends StatelessWidget {
  const QadaScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final numerals = state.settings.numerals;
          final balances = state.qadaBalances;
          final movements = state.qadaMovements;
          // توفّر التراجع عن كل إضافة بمسح واحد للسجل، لا
          // مسح كامل لكل حركة فيصير البناء تربيعيًا.
          final undoAvailabilities = autoAddUndoAvailabilities(movements);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'القضاء',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showAddSheet(context),
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة فوائت'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _SummaryHero(balances: balances, numerals: numerals),
              if (balances.suggestedNext != null) ...[
                const SizedBox(height: 12),
                _SuggestionCard(
                  prayer: balances.suggestedNext!,
                  balance: balances[balances.suggestedNext!],
                  numerals: numerals,
                  onDeduct: () => _deduct(context, balances.suggestedNext!),
                ),
              ],
              const SizedBox(height: 18),
              Text('المتبقي لكل صلاة', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < PrayerId.obligatory.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 16,
                          color: theme.colorScheme.outlineVariant,
                        ),
                      _BalanceRow(
                        prayer: PrayerId.obligatory[i],
                        balance: balances[PrayerId.obligatory[i]],
                        progress: _prayerProgress(
                          movements,
                          PrayerId.obligatory[i],
                        ),
                        numerals: numerals,
                        onDeduct: () =>
                            _deduct(context, PrayerId.obligatory[i]),
                        onAdjust: () =>
                            _showAdjustDialog(context, PrayerId.obligatory[i]),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text('سجل الحركة', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),
              if (movements.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'لا حركات بعد.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.7),
                    ),
                  ),
                )
              else
                for (final movement in movements) ...[
                  _MovementTile(
                    movement: movement,
                    numerals: numerals,
                    onDelete: () => _deleteMovement(context, movement),
                    onUndoAuto: () => _undoAuto(context, movement),
                    canUndoAuto:
                        undoAvailabilities[movement] ==
                        AutoAddUndoAvailability.available,
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }

  /// نسبة ما قُضي مما أُضيف لصلاة واحدة، من سجل الحركة.
  double? _prayerProgress(List<QadaMovement> movements, PrayerId prayer) {
    var added = 0;
    var paid = 0;
    for (final movement in movements) {
      if (movement.prayer != prayer) continue;
      if ((movement.type == QadaMovementType.add ||
              movement.type == QadaMovementType.autoAdd) &&
          movement.delta > 0) {
        added += movement.delta;
      }
      if (movement.type == QadaMovementType.deduct && movement.delta < 0) {
        paid += -movement.delta;
      }
      // تراجع عن إضافة تلقائية يلغيها من المقام، لا يُحسب قضاءً.
      if (movement.type == QadaMovementType.adjust &&
          movement.delta < 0 &&
          (movement.sourceKey?.contains(':undo:') ?? false)) {
        added += movement.delta;
      }
    }
    if (added <= 0) return null;
    return (paid / added).clamp(0.0, 1.0);
  }

  Future<void> _deduct(BuildContext context, PrayerId prayer) async {
    final messenger = ScaffoldMessenger.of(context);
    final numerals = state.settings.numerals;
    try {
      final movement = await state.deductQada(prayer);
      HapticFeedback.selectionClick();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'سجّلنا قضاء ${prayer.arabicName}. '
            'المتبقي ${formatNumber(state.qadaBalances[prayer], numerals)}.',
          ),
          action: SnackBarAction(
            label: 'تراجع',
            onPressed: () async {
              if (movement.id != null) {
                await state.deleteQadaMovement(movement.id!);
              }
            },
          ),
        ),
      );
    } on QadaBalanceException {
      if (!context.mounted) return;
      await _showZeroBalanceDialog(context, prayer);
    }
  }

  /// المتبقي صفر: نشرح بهدوء ونعرض إضافة صلاة ثم خصمها
  /// (حركتان في السجل) بدل متبقٍّ سالب لا معنى له.
  Future<void> _showZeroBalanceDialog(
    BuildContext context,
    PrayerId prayer,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('لا متبقي من ${prayer.arabicName}'),
        content: Text(
          'لا يوجد قضاء متبقٍّ مسجل لصلاة ${prayer.arabicName} الآن. '
          'إن كنت قضيتَها فعلًا، نضيفها إلى المتبقي ثم نخصمها، '
          'فيبقى السجل واضحًا والمتبقي صفرًا كما هو.',
          style: const TextStyle(height: 1.7),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إضافة ثم خصم'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await state.addQadaBalances({
      prayer: 1,
    }, note: 'أُضيفت عند تسجيل قضاء بلا متبقٍّ سابق');
    await state.deductQada(prayer);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('سجّلنا قضاء ${prayer.arabicName}.')),
    );
  }

  Future<void> _deleteMovement(
    BuildContext context,
    QadaMovement movement,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الحركة؟'),
        content: const Text('سيتغير المتبقي عليك بحسب هذه الحركة.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      if (movement.id != null) {
        await state.deleteQadaMovement(movement.id!);
      }
      messenger.showSnackBar(
        const SnackBar(content: Text('حُذفت الحركة من السجل.')),
      );
    } on QadaBalanceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  /// التراجع عن إضافة تلقائية لأنه صلّاها ونسي التسجيل:
  /// تُسجَّل مؤدّاة في تاريخها وتُلغى الإضافة، فلا تعود عند
  /// إعادة فتح التطبيق.
  Future<void> _undoAuto(BuildContext context, QadaMovement movement) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('التراجع عن إضافة ${movement.prayer.arabicName}'),
        content: const Text(
          'أُضيفت هذه الصلاة إلى المتبقي عليك تلقائيًا بعد خروج '
          'وقتها دون تسجيل.',
          style: TextStyle(height: 1.7),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('صلّيتها ونسيت التسجيل'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final outcome = await state.resolveAutoQadaAsPrayed(movement);
      // الرسالة بحسب ما حدث فعلًا: الحالة قد تتغير بين عرض
      // الزر وتأكيد الحوار (قضاء من إشعار مثلًا).
      final message = switch (outcome) {
        AutoQadaUndoOutcome.undone =>
          'سجّلنا ${movement.prayer.arabicName} مؤدّاة في '
              'تاريخها، وأُلغيت إضافتها إلى المتبقي عليك.',
        AutoQadaUndoOutcome.nothingPending =>
          'سجّلنا ${movement.prayer.arabicName} مؤدّاة في '
              'تاريخها. إضافتها التلقائية لم تعد قائمة، فلم '
              'يتغيّر المتبقي عليك.',
        AutoQadaUndoOutcome.balanceZero =>
          'سجّلنا ${movement.prayer.arabicName} مؤدّاة في '
              'تاريخها. المتبقي من قضائها صفر الآن، فلم يتغيّر '
              'المتبقي عليك.',
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on QadaBalanceException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _showAddSheet(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _AddBalanceSheet(state: state),
    );
  }

  Future<void> _showAdjustDialog(BuildContext context, PrayerId prayer) {
    return showDialog<void>(
      context: context,
      builder: (context) => _AdjustDialog(state: state, prayer: prayer),
    );
  }
}
