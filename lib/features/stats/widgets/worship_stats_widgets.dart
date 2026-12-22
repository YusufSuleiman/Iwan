part of '../stats_screen.dart';

// بطاقتا القضاء والعبادات والسنن وصف التقدم المشترك.

class _QadaWorshipCard extends StatelessWidget {
  const _QadaWorshipCard({
    required this.state,
    required this.worship,
    required this.numerals,
  });

  final AppState state;
  final WorshipStatsSummary worship;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final balances = state.qadaBalances;
    final qadaProgress = balances.progress;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _ProgressRow(
            icon: Icons.history_outlined,
            title: 'القضاء',
            value: balances.totalAdded == 0 && balances.isEmpty
                ? 'لا فوائت مسجلة بعد'
                : 'المتبقي ${formatNumber(balances.totalRemaining, numerals)}',
            detail: balances.totalAdded == 0
                ? 'عند تسجيل فوائت سيظهر تقدمك هنا.'
                : 'قضيتَ ${formatNumber(balances.totalPaid, numerals)} من '
                      '${formatNumber(balances.totalAdded, numerals)} أُضيفت'
                      '${qadaProgress == null ? '' : '، ${formatPercent(qadaProgress * 100, numerals)}'}',
            progress: qadaProgress,
          ),
          Divider(
            height: 1,
            indent: 16,
            color: theme.colorScheme.outlineVariant,
          ),
          _ProgressRow(
            icon: Icons.volunteer_activism_outlined,
            title: 'الصدقة',
            value: worship.charityDue == 0
                ? 'لا فترات مستحقة بعد'
                : '${formatNumber(worship.charityDone, numerals)}/'
                      '${formatNumber(worship.charityDue, numerals)} فترات',
            detail: worship.charityDue == 0
                ? 'ستظهر الاستمرارية بعد أول تسجيل وفترة مستحقة.'
                : '${worship.charityPercent == null ? '' : '${formatPercent(worship.charityPercent!, numerals)}، '}'
                      'آخر حتى ${formatNumber(8, numerals)} فترات مستحقة '
                      'منذ بدء التتبع',
            progress: worship.charityPercent == null
                ? null
                : worship.charityPercent! / 100,
          ),
          Divider(
            height: 1,
            indent: 16,
            color: theme.colorScheme.outlineVariant,
          ),
          _ProgressRow(
            icon: Icons.nightlight_outlined,
            title: 'الصيام',
            value:
                '${formatNumber(worship.fastingDone, numerals)} أيام '
                'آخر ${formatNumber(30, numerals)} يومًا',
            detail: worship.fastingScheduledDue == 0
                ? 'هذا الشهر ${formatNumber(worship.fastingThisMonth, numerals)} أيام. '
                      'لا أيام مجدولة مستحقة بعد بأنماطك الحالية.'
                : 'المجدول بأنماطك الحالية: '
                      '${formatNumber(worship.fastingScheduledDone, numerals)}/'
                      '${formatNumber(worship.fastingScheduledDue, numerals)}'
                      '${worship.fastingPercent == null ? '' : '، ${formatPercent(worship.fastingPercent!, numerals)}'}'
                      '، هذا الشهر ${formatNumber(worship.fastingThisMonth, numerals)}',
            progress: worship.fastingPercent == null
                ? null
                : worship.fastingPercent! / 100,
          ),
          Divider(
            height: 1,
            indent: 16,
            color: theme.colorScheme.outlineVariant,
          ),
          _ProgressRow(
            icon: Icons.menu_book_outlined,
            title: 'ورد القرآن',
            value:
                '${formatNumber(worship.wirdPages30, numerals)} صفحة '
                'آخر ${formatNumber(30, numerals)} يومًا',
            detail:
                'الختمة ${formatPercent(worship.wirdKhatmaProgress * 100, numerals)} '
                '• الصفحة ${formatNumber(worship.wirdNextPage, numerals)}'
                '${worship.wirdCompletedKhatmas > 0 ? '، ختمات متمة ${formatNumber(worship.wirdCompletedKhatmas, numerals)}' : ''}'
                '، بلغت الهدف ${formatNumber(worship.wirdGoalDays30, numerals)} أيام'
                '${worship.wirdStreak > 0 ? '، سلسلة ${formatDays(worship.wirdStreak, numerals)}' : ''}',
            progress: worship.wirdKhatmaProgress,
          ),
        ],
      ),
    );
  }
}

class _SunnahStatsCard extends StatelessWidget {
  const _SunnahStatsCard({required this.summary, required this.numerals});

  final SunnahStatsSummary summary;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (!summary.hasData) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'لم تُسجَّل سنن بعد. ستظهر هنا بعد أول تسجيل من '
            'بطاقة سنن اليوم.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _ProgressRow(
            icon: Icons.wb_twilight_outlined,
            title: 'سنن آخر ${formatNumber(summary.days, numerals)} يومًا',
            value:
                '${formatNumber(summary.done, numerals)}/'
                '${formatNumber(summary.possible, numerals)}'
                '${summary.percent == null ? '' : '، ${formatPercent(summary.percent!, numerals)}'}',
            detail:
                'منذ أول تسجيل معروف داخل الفترة '
                '(${formatDays(summary.trackedDays, numerals)}). '
                'الرواتب ${formatNumber(summary.rawatibDone, numerals)}، '
                'وأيام اكتملت فيها السنن السبع: '
                '${formatNumber(summary.completeDays, numerals)}.',
            progress: summary.percent == null ? null : summary.percent! / 100,
          ),
          Divider(height: 1, indent: 16, color: scheme.outlineVariant),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in SunnahItem.values)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondaryContainer.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(
                      '${item.arabicName}: '
                      '${formatNumber(summary.perItem[item] ?? 0, numerals)}/'
                      '${formatNumber(summary.trackedDays, numerals)}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.detail,
    required this.progress,
  });

  final IconData icon;
  final String title;
  final String value;
  final String detail;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: scheme.secondary),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 34),
            child: Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0),
                  minHeight: 7,
                  color: scheme.secondary,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
