part of '../stats_screen.dart';

// بطاقتا الاتجاه وتفصيل كل صلاة.

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.stats, required this.numerals});

  final PrayerStatsSummary stats;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final buckets = stats.trend;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        child: Column(
          children: [
            SizedBox(
              height: 104,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < buckets.length; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: _TrendBar(
                        bucket: buckets[i],
                        numerals: numerals,
                        showLabel: _showLabel(i, buckets.length),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _LegendDot(color: scheme.primary, label: 'مسجلة'),
                const SizedBox(width: 14),
                _LegendDot(
                  color: scheme.secondary,
                  label: stats.period == StatsPeriod.twoMonths
                      ? 'أسبوع مكتمل'
                      : 'يوم مكتمل',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool _showLabel(int index, int length) {
    if (length <= 9) return true;
    if (length <= 14) return index.isEven || index == length - 1;
    return index % 5 == 0 || index == length - 1;
  }
}

class _TrendBar extends StatelessWidget {
  const _TrendBar({
    required this.bucket,
    required this.numerals,
    required this.showLabel,
  });

  final TrendBucket bucket;
  final NumeralSystem numerals;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final adherence = bucket.adherence;
    final fraction = ((adherence ?? 0) / 100).clamp(0.0, 1.0);
    final complete = bucket.due > 0 && bucket.prayed == bucket.due;
    final label = bucket.start == bucket.end
        ? formatDayLabel(bucket.start, numerals)
        : '${formatDayLabel(bucket.start, numerals)} إلى '
              '${formatDayLabel(bucket.end, numerals)}';
    return Semantics(
      label:
          '$label: ${formatNumber(bucket.prayed, numerals)} من '
          '${formatNumber(bucket.due, numerals)}',
      child: Tooltip(
        message:
            '$label\n${formatNumber(bucket.prayed, numerals)}/'
            '${formatNumber(bucket.due, numerals)}',
        triggerMode: TooltipTriggerMode.tap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: bucket.due == 0
                      ? 0.015
                      : fraction == 0
                      ? 0.04
                      : fraction,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: bucket.due == 0
                          ? scheme.outlineVariant
                          : complete
                          ? scheme.secondary
                          : scheme.primary,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(5),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 16,
              child: showLabel
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatNumber(bucket.start.day, numerals),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({required this.stats, required this.numerals});

  final PrayerStatsSummary stats;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < stats.breakdown.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                color: theme.colorScheme.outlineVariant,
              ),
            _BreakdownRow(
              item: stats.breakdown[i],
              numerals: numerals,
              highlighted: stats.breakdown[i].prayer == stats.weakestPrayer,
            ),
          ],
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.item,
    required this.numerals,
    required this.highlighted,
  });

  final PrayerBreakdown item;
  final NumeralSystem numerals;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final adherence = item.adherence;
    final details = <String>[
      '${formatNumber(item.prayed, numerals)}/'
          '${formatNumber(item.due, numerals)} مسجلة',
      if (item.onTime > 0) 'في وقتها ${formatNumber(item.onTime, numerals)}',
      if (item.late > 0) 'متأخرة ${formatNumber(item.late, numerals)}',
      if (item.missed > 0) 'فائتة ${formatNumber(item.missed, numerals)}',
      if (item.mosquePercent != null && item.mosquePercent! > 0)
        'مسجد ${formatPercent(item.mosquePercent!, numerals)}',
      if (item.unrecorded > 0)
        '${formatNumber(item.unrecorded, numerals)} غير مسجلة',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.prayer.arabicName,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'الأقل تسجيلًا',
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSecondaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                adherence == null ? '—' : formatPercent(adherence, numerals),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ((adherence ?? 0) / 100).clamp(0.0, 1.0),
              minHeight: 7,
              color: highlighted ? scheme.secondary : scheme.primary,
              backgroundColor: scheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 7),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final detail in details)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    detail,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
