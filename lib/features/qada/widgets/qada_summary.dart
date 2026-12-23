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
              color: fg.withValues(alpha: 0.96),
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
              color: fg.withValues(alpha: 0.96),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            balances.totalAdded == 0
                ? 'لا فوائت مسجلة'
                : 'قضيتَ ${formatNumber(balances.totalPaid, numerals)} '
                      'من ${formatNumber(balances.totalAdded, numerals)} أُضيفت.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fg.withValues(alpha: 0.96),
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
                color: fg.withValues(alpha: 0.96),
              ),
            ),
          ],
        ],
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
    final text = Text(
      'اقتراح اليوم: ${prayer.arabicName} '
      '(متبقٍّ ${formatNumber(balance, numerals)})',
      style: theme.textTheme.bodyMedium?.copyWith(
        color: scheme.onSecondaryContainer,
        height: 1.6,
      ),
    );
    final button = FilledButton.tonal(
      onPressed: onDeduct,
      child: const Text('سجّلت قضاء'),
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: text),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: button,
                  ),
                ],
              )
            : Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: text),
                  const SizedBox(width: 8),
                  button,
                ],
              ),
      ),
    );
  }
}
