part of '../stats_screen.dart';

// بطاقات ملخص الصلاة: البطل والرؤى والأسبوع والشبكة.

class _EmptyPrayerStats extends StatelessWidget {
  const _EmptyPrayerStats();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Icon(Icons.bar_chart_outlined, size: 44, color: scheme.secondary),
            const SizedBox(height: 16),
            Text(
              'لا صلوات مسجلة بعد.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStats extends StatelessWidget {
  const _HeroStats({required this.stats, required this.numerals});

  final PrayerStatsSummary stats;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const fg = IwanColors.heroForeground;
    final adherence = stats.adherence ?? 0;
    final delta = stats.adherenceDelta;
    return ArchCard(
      padding: const EdgeInsets.fromLTRB(28, 74, 28, 22),
      child: Column(
        children: [
          Text(
            'آخر ${formatDigits(stats.period.arabicLabel, numerals)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: fg.withValues(alpha: 0.96),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formatPercent(adherence, numerals),
            style: theme.textTheme.displayLarge?.copyWith(
              color: fg,
              fontWeight: FontWeight.bold,
              height: 1.05,
            ),
          ),
          Text(
            'سجّلت ${formatNumber(stats.prayed, numerals)} من '
            '${formatNumber(stats.due, numerals)} صلاة دخل وقتها',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: fg.withValues(alpha: 0.96),
            ),
          ),
          if (stats.unrecorded > 0 || stats.explicitNotPrayed > 0) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (stats.unrecorded > 0)
                  '${formatNumber(stats.unrecorded, numerals)} غير مسجلة',
                if (stats.explicitNotPrayed > 0)
                  '${formatNumber(stats.explicitNotPrayed, numerals)} '
                      'مسجلة غير مؤدّاة',
              ].join('، '),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg.withValues(alpha: 0.96),
              ),
            ),
          ],
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (adherence / 100).clamp(0.0, 1.0),
              minHeight: 10,
              color: IwanPalette.of(context).accentSoft,
              backgroundColor: fg.withValues(alpha: 0.25),
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: 10),
            Text(
              delta.abs() < 0.5
                  ? 'مثل الفترة السابقة تقريبًا'
                  : delta > 0
                  ? '+${formatNumber(delta.round(), numerals)} نقطة عن الفترة السابقة'
                  : '−${formatNumber(delta.abs().round(), numerals)} نقطة عن الفترة السابقة',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg.withValues(alpha: 0.96),
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.summary, required this.numerals});

  final WeeklySummary summary;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final current = summary.current;
    final delta = current.adherenceDelta;
    final facts = <String>[
      if (current.due > 0)
        'في وقتها ${formatNumber(current.onTimeCount, numerals)}'
            ' • متأخرة ${formatNumber(current.lateCount, numerals)}'
            ' • فائتة ${formatNumber(current.missedCount, numerals)}',
      if (summary.bestProgressPrayer != null)
        'أفضل تقدم: ${summary.bestProgressPrayer!.arabicName} '
            '+${formatNumber(summary.bestProgressDelta!.round(), numerals)} نقطة',
      if (summary.weakestPrayer != null)
        'الأقل تسجيلًا: ${summary.weakestPrayer!.arabicName}',
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_view_week_outlined,
                  color: scheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'آخر ${formatNumber(7, numerals)} أيام',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (current.adherence != null)
                  Text(
                    formatPercent(current.adherence!, numerals),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
              ],
            ),
            if (delta != null) ...[
              const SizedBox(height: 2),
              Text(
                delta.abs() < 0.5
                    ? 'مثل الأيام السبعة السابقة تقريبًا'
                    : delta > 0
                    ? '+${formatNumber(delta.round(), numerals)} نقطة عن الأيام السبعة السابقة'
                    : '−${formatNumber(delta.abs().round(), numerals)} نقطة عن الأيام السبعة السابقة',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (facts.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final fact in facts)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        fact,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.stats, required this.numerals});

  final PrayerStatsSummary stats;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final amber = isDark ? IwanColors.amberDark : IwanColors.amber;
    final segments = <(String, int, Color)>[
      ('في وقتها', stats.onTimeCount, scheme.primary),
      ('متأخرة', stats.lateCount, amber),
      ('فائتة', stats.missedCount, scheme.error),
      if (stats.pendingCount > 0)
        ('لم يخرج وقتها', stats.pendingCount, scheme.outline),
      if (stats.beforeTimeCount > 0)
        ('قبل وقتها', stats.beforeTimeCount, scheme.secondary),
      // لون بتباين واضح من عائلة الثيم، لا outlineVariant
      // شبه المختفي على البطاقة.
      ('غير مسجلة', stats.unrecorded, IwanPalette.of(context).unrecorded),
    ];
    return Column(
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule_outlined, color: scheme.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'توقيت الصلوات',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${formatNumber(stats.due, numerals)} صلاة',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 14,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (_, count, color) in segments)
                          if (count > 0)
                            Expanded(
                              flex: count,
                              child: ColoredBox(color: color),
                            ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  children: [
                    for (final (label, count, color) in segments)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$label ${formatNumber(count, numerals)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                if (stats.mostLatePrayer != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'الأكثر تأخرًا: ${stats.mostLatePrayer!.arabicName}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _StatCard(
                label: 'في المسجد',
                value: stats.mosquePercent == null
                    ? '—'
                    : formatPercent(stats.mosquePercent!, numerals),
                detail:
                    '${formatNumber(stats.mosqueCount, numerals)}/'
                    '${formatNumber(stats.prayed, numerals)} مسجلة',
                icon: Icons.mosque_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'أيام مكتملة',
                value: formatDays(stats.completeDays, numerals),
                detail: 'آخر ${formatDays(60, numerals)}',
                icon: Icons.calendar_month_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'السلسلة',
                value: formatDays(stats.currentCompleteStreak, numerals),
                detail:
                    'الحالية، الأطول ${formatDays(stats.bestCompleteStreak, numerals)}',
                icon: Icons.local_fire_department_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.detail,
    required this.icon,
  });

  final String label;
  final String value;
  final String detail;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 15, color: scheme.primary),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // القيمة مع وحدتها («٥ أيام») على سطر واحد دائمًا،
            // وتصغر بدل أن تلتف أو تفيض في البطاقة الضيقة.
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              detail,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
