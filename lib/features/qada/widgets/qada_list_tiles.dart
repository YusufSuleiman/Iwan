part of '../qada_screen.dart';

// جزء من شاشة القضاء: صف المتبقي لكل صلاة وعنصر سجل الحركة.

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
    final info = Column(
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
              semanticsLabel:
                  'تقدّم قضاء ${prayer.arabicName} '
                  '${formatNumber((progress! * 100).round(), numerals)} بالمئة',
              value: progress,
              minHeight: 5,
              color: scheme.secondary,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
        ],
      ],
    );
    final actions = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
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
    );
    // خط نظام كبير: الأزرار تحت المعلومات بدل مزاحمتها.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: actions,
                ),
              ],
            )
          : Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 8),
                actions,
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
    required this.onUndoAuto,
    required this.canUndoAuto,
  });

  final QadaMovement movement;
  final NumeralSystem numerals;
  final VoidCallback onDelete;
  final VoidCallback onUndoAuto;

  /// هل التراجع عن هذه الإضافة التلقائية ممكن الآن فعلًا؟
  /// بعد قضائها أو التراجع عنها يختفي الزر بدل أن يعرض فعلًا
  /// مصيره الرفض أو اللاشيء.
  final bool canUndoAuto;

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
      QadaMovementType.autoAdd => Icons.schedule_outlined,
      QadaMovementType.deduct => Icons.check_circle_outline,
      QadaMovementType.adjust => Icons.tune_outlined,
    };
    // تاريخ الصلاة الفائتة الأصلي يظهر صراحة، لا تاريخ الإضافة فقط.
    final origin = movement.originDateKey == null
        ? null
        : 'تاريخ الصلاة الفائتة: '
              '${formatGregorianLabel(dateFromKey(movement.originDateKey!), numerals)}';
    final subtitle = [
      ?origin,
      when,
      if (movement.note != null && movement.note!.isNotEmpty) movement.note!,
    ].join('\n');
    return Card(
      child: ListTile(
        leading: Icon(icon, color: scheme.secondary),
        title: Text(
          '${movement.type.arabicName} ${movement.prayer.arabicName} '
          '$sign$amount',
        ),
        subtitle: Text(subtitle, style: const TextStyle(height: 1.5)),
        isThreeLine: subtitle.contains('\n'),
        trailing: movement.isAutoAdd
            ? (canUndoAuto
                  ? TextButton.icon(
                      onPressed: onUndoAuto,
                      icon: const Icon(Icons.undo_outlined),
                      label: const Text('تراجع'),
                    )
                  : null)
            : IconButton(
                tooltip: 'حذف الحركة',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
      ),
    );
  }
}
