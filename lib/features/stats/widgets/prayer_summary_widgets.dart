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
              'ستظهر إحصائيات الصلاة هنا بعد أن تسجّل أول صلاة. '
              'كل صلاة تسجّلها تقرّب الصورة أكثر.',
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
      padding: const EdgeInsets.fromLTRB(28, 66, 28, 22),
      child: Column(
        children: [
          Text(
            'تسجيل الصلوات في آخر '
            '${formatDigits(stats.period.arabicLabel, numerals)}',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: fg.withValues(alpha: 0.88),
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
              color: fg.withValues(alpha: 0.92),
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
                color: fg.withValues(alpha: 0.82),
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
                  ? 'ثبات قريب من الفترة السابقة.'
                  : delta > 0
                  ? 'أعلى بـ${formatNumber(delta.round(), numerals)} '
                        'نقطة مئوية من الفترة السابقة.'
                  : 'أقل بـ${formatNumber(delta.abs().round(), numerals)} '
                        'نقطة مئوية من الفترة السابقة؛ '
                        'العودة تبدأ بصلاة واحدة.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: fg.withValues(alpha: 0.9),
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.stats, required this.numerals});

  final PrayerStatsSummary stats;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final weakest = stats.weakestPrayer;
    final breakdown = weakest == null
        ? null
        : stats.breakdown.firstWhere((item) => item.prayer == weakest);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              child: Icon(
                weakest == null ? Icons.eco_outlined : Icons.lightbulb_outline,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weakest == null
                        ? 'ثبات جميل في هذه الفترة'
                        : 'أقرب فرصة للتحسين: ${weakest.arabicName}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    weakest == null
                        ? 'لا تبرز صلاة بعينها كأقل تسجيلًا الآن. '
                              'حافظ على الإيقاع نفسه بهدوء.'
                        : 'نسبة تسجيلها '
                              '${formatPercent(breakdown!.adherence!, numerals)} '
                              'في الفترة المختارة. ربطها بعادة ثابتة '
                              'أو تذكير أقرب قد يجعل تسجيلها أسهل.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.65,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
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
    final lines = <String>[
      if (current.adherence != null)
        'سجّلت ${formatPercent(current.adherence!, numerals)} مما دخل '
            'وقته هذا الأسبوع'
            '${delta == null || delta.abs() < 0.5
                ? '، بثبات قريب من الأسبوع السابق.'
                : delta > 0
                ? '، أعلى بـ${formatNumber(delta.round(), numerals)} نقطة من الأسبوع السابق.'
                : '، أقل بـ${formatNumber(delta.abs().round(), numerals)} نقطة من الأسبوع السابق؛ العودة تبدأ بصلاة واحدة.'}',
      if (current.due > 0)
        'التوقيت: في وقتها ${formatNumber(current.onTimeCount, numerals)}'
            '، متأخرة في وقتها ${formatNumber(current.lateCount, numerals)}'
            '، فائتة ${formatNumber(current.missedCount, numerals)}.',
      if (summary.bestProgressPrayer != null)
        'أفضل تقدم: ${summary.bestProgressPrayer!.arabicName} تحسّن '
            'تسجيلها ${formatNumber(summary.bestProgressDelta!.round(), numerals)} '
            'نقطة عن الأسبوع السابق.',
      if (summary.weakestPrayer != null)
        'أقرب فرصة للتحسين: ${summary.weakestPrayer!.arabicName}.',
      summary.step,
    ];
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: scheme.secondaryContainer,
              child: Icon(
                Icons.calendar_view_week_outlined,
                color: scheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ملخص الأسبوع', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  for (final line in lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        line,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.65,
                        ),
                      ),
                    ),
                ],
              ),
            ),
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
    final mostLate = stats.mostLatePrayer;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'في المسجد',
                value: stats.mosquePercent == null
                    ? '—'
                    : formatPercent(stats.mosquePercent!, numerals),
                detail:
                    '${formatNumber(stats.mosqueCount, numerals)} من '
                    '${formatNumber(stats.prayed, numerals)} مسجلة',
                icon: Icons.mosque_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'في وقتها',
                value: stats.onTimePercent == null
                    ? '—'
                    : formatPercent(stats.onTimePercent!, numerals),
                detail:
                    '${formatNumber(stats.onTimeCount, numerals)} من '
                    '${formatNumber(stats.due, numerals)} دخل وقتها',
                icon: Icons.schedule_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'متأخرة في وقتها',
                value: stats.latePercent == null
                    ? '—'
                    : formatPercent(stats.latePercent!, numerals),
                detail: mostLate == null
                    ? '${formatNumber(stats.lateCount, numerals)} صلاة'
                    : '${formatNumber(stats.lateCount, numerals)} صلاة'
                          '، الأكثر: ${mostLate.arabicName}',
                icon: Icons.hourglass_bottom_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'فائتة',
                value: stats.missedPercent == null
                    ? '—'
                    : formatPercent(stats.missedPercent!, numerals),
                detail:
                    '${formatNumber(stats.missedCount, numerals)} صلاة'
                    '${stats.unrecorded > 0 ? '، و${formatNumber(stats.unrecorded, numerals)} غير مسجلة' : ''}',
                icon: Icons.event_busy_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                label: 'أيام مكتملة',
                // الوحدة بجانب القيمة: الصفر المشرقي وحده نقطة
                // صغيرة في الخط العريض فتبدو القيمة مفقودة.
                value: formatDays(stats.completeDays, numerals),
                detail: 'في آخر ${formatDays(60, numerals)}',
                icon: Icons.calendar_month_outlined,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatCard(
                label: 'سلسلة أيام مكتملة',
                value: formatDays(stats.currentCompleteStreak, numerals),
                detail:
                    'الأطول ${formatDays(stats.bestCompleteStreak, numerals)}',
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: scheme.secondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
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
