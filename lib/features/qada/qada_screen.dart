// شاشة قضاء الفوائت: المتبقي لكل صلاة، إضافة بمعاينة واضحة،
// خصم سريع مع تراجع، تعديل يدوي بسبب، وسجل حركة كامل.
// اللغة هادئة ومشجعة، والاقتراح تنظيمي فقط لا فتوى.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import 'qada_models.dart';
import 'qada_repository.dart';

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
              const SizedBox(height: 12),
              _QuickStats(balances: balances, numerals: numerals),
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
                      'لا حركات بعد. أضف فوائت بالصلوات أو الأيام أو '
                      'الشهور، وكل قضاء تسجّله سيظهر هنا.',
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
      if (movement.type == QadaMovementType.add && movement.delta > 0) {
        added += movement.delta;
      }
      if (movement.type == QadaMovementType.deduct && movement.delta < 0) {
        paid += -movement.delta;
      }
    }
    if (added == 0) return null;
    return (paid / added).clamp(0.0, 1.0);
  }

  Future<void> _deduct(BuildContext context, PrayerId prayer) async {
    final messenger = ScaffoldMessenger.of(context);
    final numerals = state.settings.numerals;
    try {
      final movement = await state.deductQada(prayer);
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

class _SummaryHero extends StatelessWidget {
  const _SummaryHero({required this.balances, required this.numerals});

  final QadaBalances balances;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const fg = IwanColors.heroForeground;
    final progress = balances.progress;
    return ArchCard(
      padding: const EdgeInsets.fromLTRB(28, 66, 28, 20),
      child: Column(
        children: [
          Text(
            balances.isEmpty ? 'لا شيء عليك من القضاء' : 'المتبقي عليك من القضاء',
            style: theme.textTheme.titleMedium?.copyWith(
              color: fg.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formatNumber(balances.totalRemaining, numerals),
            style: theme.textTheme.displayMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'صلاة',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fg.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            balances.totalAdded == 0
                ? 'أضف ما تريد قضاءه، ولو تقديرًا، وسنتتبعه معًا خطوة بخطوة.'
                : 'قضيتَ ${formatNumber(balances.totalPaid, numerals)} '
                      'من ${formatNumber(balances.totalAdded, numerals)} أُضيفت. '
                      'كل صلاة تُقضى خطوة حقيقية.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fg.withValues(alpha: 0.9),
              height: 1.6,
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: IwanPalette.of(context).accentSoft,
                backgroundColor: fg.withValues(alpha: 0.25),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'أنجزت ${formatPercent(progress * 100, numerals)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.9),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickStats extends StatelessWidget {
  const _QuickStats({required this.balances, required this.numerals});

  final QadaBalances balances;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final progress = balances.progress;
    return Row(
      children: [
        _StatCell(
          label: 'أُضيفت',
          value: formatNumber(balances.totalAdded, numerals),
        ),
        const SizedBox(width: 10),
        _StatCell(
          label: 'قُضيت',
          value: formatNumber(balances.totalPaid, numerals),
        ),
        const SizedBox(width: 10),
        _StatCell(
          label: 'الإنجاز',
          value: progress == null
              ? '—'
              : formatPercent(progress * 100, numerals),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.prayer,
    required this.balance,
    required this.numerals,
    required this.onDeduct,
  });

  final PrayerId prayer;
  final int balance;
  final NumeralSystem numerals;
  final VoidCallback onDeduct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.lightbulb_outline, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'اقتراح اليوم: قضاء ${prayer.arabicName} '
                '(متبقٍّ ${formatNumber(balance, numerals)}).\n'
                'اقتراح تنظيمي فقط، والترتيب لك.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSecondaryContainer,
                  height: 1.6,
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: onDeduct,
              child: const Text('سجّلت قضاء'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.prayer,
    required this.balance,
    required this.progress,
    required this.numerals,
    required this.onDeduct,
    required this.onAdjust,
  });

  final PrayerId prayer;
  final int balance;
  final double? progress;
  final NumeralSystem numerals;
  final VoidCallback onDeduct;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        prayer.arabicName,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        balance == 0
                            ? 'لا متبقٍّ'
                            : 'متبقٍّ ${formatNumber(balance, numerals)}',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                if (progress != null) ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: scheme.secondary,
                      backgroundColor: scheme.surfaceContainerHighest,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'تعديل يدوي',
            onPressed: onAdjust,
            icon: const Icon(Icons.tune_outlined),
          ),
          FilledButton.tonal(
            onPressed: onDeduct,
            child: const Text('سجّلت قضاء'),
          ),
        ],
      ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({
    required this.movement,
    required this.numerals,
    required this.onDelete,
  });

  final QadaMovement movement;
  final NumeralSystem numerals;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final sign = movement.delta > 0 ? '+' : '−';
    final amount = formatNumber(movement.delta.abs(), numerals);
    final date = movement.createdAt;
    final when =
        '${formatDayLabel(date, numerals)} • '
        '${formatTime(date, numerals)}';
    final icon = switch (movement.type) {
      QadaMovementType.add => Icons.add_circle_outline,
      QadaMovementType.deduct => Icons.check_circle_outline,
      QadaMovementType.adjust => Icons.tune_outlined,
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, color: scheme.secondary),
        title: Text(
          '${movement.type.arabicName} ${movement.prayer.arabicName} '
          '$sign$amount',
        ),
        subtitle: Text(
          movement.note == null || movement.note!.isEmpty
              ? when
              : '$when\n${movement.note}',
          style: const TextStyle(height: 1.5),
        ),
        isThreeLine: movement.note != null && movement.note!.isNotEmpty,
        trailing: IconButton(
          tooltip: 'حذف الحركة',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

/// ورقة إضافة الفوائت: وضع الإدخال، مدخلاته، معاينة حية، تأكيد.
class _AddBalanceSheet extends StatefulWidget {
  const _AddBalanceSheet({required this.state});

  final AppState state;

  @override
  State<_AddBalanceSheet> createState() => _AddBalanceSheetState();
}

class _AddBalanceSheetState extends State<_AddBalanceSheet> {
  var _mode = QadaAddMode.days;
  final _prayerControllers = {
    for (final prayer in PrayerId.obligatory) prayer: TextEditingController(),
  };
  final _daysController = TextEditingController();
  final _monthsController = TextEditingController();
  final _daysPerMonthController = TextEditingController(
    text: '$defaultQadaDaysPerMonth',
  );
  final _noteController = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    for (final controller in _prayerControllers.values) {
      controller.dispose();
    }
    _daysController.dispose();
    _monthsController.dispose();
    _daysPerMonthController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Map<PrayerId, int> get _preview => qadaAddPreview(
    mode: _mode,
    prayerCounts: {
      for (final prayer in PrayerId.obligatory)
        prayer: parseLocalizedInt(_prayerControllers[prayer]!.text) ?? 0,
    },
    days: parseLocalizedInt(_daysController.text) ?? 0,
    months: parseLocalizedInt(_monthsController.text) ?? 0,
    daysPerMonth:
        parseLocalizedInt(_daysPerMonthController.text) ??
        defaultQadaDaysPerMonth,
  );

  int get _previewTotal => _preview.values.fold(0, (sum, value) => sum + value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numerals = widget.state.settings.numerals;
    final preview = _preview;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إضافة فوائت للقضاء', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'التقدير يكفي؛ يمكنك تعديل المتبقي في أي وقت.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<QadaAddMode>(
              segments: [
                for (final mode in QadaAddMode.values)
                  ButtonSegment(value: mode, label: Text(mode.arabicName)),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) =>
                  setState(() => _mode = selection.first),
            ),
            const SizedBox(height: 16),
            if (_mode == QadaAddMode.prayers)
              for (final prayer in PrayerId.obligatory) ...[
                _numberField(
                  controller: _prayerControllers[prayer]!,
                  label: 'عدد صلوات ${prayer.arabicName}',
                ),
                const SizedBox(height: 10),
              ]
            else if (_mode == QadaAddMode.days) ...[
              _numberField(
                controller: _daysController,
                label: 'عدد الأيام',
                helper: 'كل يوم صلاة واحدة من كل نوع من الخمس.',
              ),
            ] else ...[
              _numberField(controller: _monthsController, label: 'عدد الشهور'),
              const SizedBox(height: 10),
              _numberField(
                controller: _daysPerMonthController,
                label: 'أيام الشهر',
                helper: 'الافتراضي ٣٠ يومًا، عدّله إن أردت قبل التأكيد.',
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'ملحوظة (اختيارية)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            Text('المعاينة: سيُضاف', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    for (final prayer in PrayerId.obligatory)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(child: Text(prayer.arabicName)),
                            Text(
                              '+${formatNumber(preview[prayer] ?? 0, numerals)}',
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    Row(
                      children: [
                        const Expanded(child: Text('المجموع')),
                        Text(
                          formatNumber(_previewTotal, numerals),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving || _previewTotal == 0 ? null : _confirm,
                    child: const Text('تأكيد الإضافة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    String? helper,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final note = _noteController.text.trim();
    await widget.state.addQadaBalances(
      _preview,
      note: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('أُضيفت الفوائت. خطوة بخطوة، بلا عجلة.')),
    );
  }
}

/// حوار التعديل اليدوي لصلاة واحدة مع سبب ومعاينة المتبقي الجديد.
class _AdjustDialog extends StatefulWidget {
  const _AdjustDialog({required this.state, required this.prayer});

  final AppState state;
  final PrayerId prayer;

  @override
  State<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends State<_AdjustDialog> {
  var _delta = 1;
  final _noteController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final numerals = widget.state.settings.numerals;
    final balance = widget.state.qadaBalances[widget.prayer];
    final newBalance = balance + _delta;
    return AlertDialog(
      title: Text('تعديل متبقي ${widget.prayer.arabicName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'المتبقي الحالي ${formatNumber(balance, numerals)}، '
            'وسيصبح ${formatNumber(newBalance, numerals)}.',
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'إنقاص',
                onPressed: () => setState(() => _delta--),
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 72,
                child: Text(
                  _delta > 0
                      ? '+${formatNumber(_delta, numerals)}'
                      : '−${formatNumber(-_delta, numerals)}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'زيادة',
                onPressed: () => setState(() => _delta++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _noteController,
            decoration: const InputDecoration(
              labelText: 'سبب التعديل',
              border: OutlineInputBorder(),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: _delta == 0 || newBalance < 0 ? null : _confirm,
          child: const Text('حفظ التعديل'),
        ),
      ],
    );
  }

  Future<void> _confirm() async {
    final note = _noteController.text.trim();
    try {
      await widget.state.adjustQada(
        widget.prayer,
        _delta,
        note: note.isEmpty ? null : note,
      );
      if (!mounted) return;
      Navigator.pop(context);
    } on QadaBalanceException catch (e) {
      setState(() => _error = e.message);
    }
  }
}
