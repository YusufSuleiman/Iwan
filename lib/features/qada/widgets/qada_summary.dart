part of '../qada_screen.dart';

// جزء من شاشة القضاء: بطاقة الملخص والإحصاءات السريعة وبطاقة الاقتراح.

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
            balances.isEmpty
                ? 'لا شيء عليك من القضاء'
                : 'المتبقي عليك من القضاء',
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
