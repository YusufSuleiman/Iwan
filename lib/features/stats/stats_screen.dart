// الإحصائيات وسجل الأيام: مشتقة من سجلات الصلاة الحقيقية،
// بلغة هادئة دون تأنيب.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_record.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final numerals = state.settings.numerals;
          final now = DateTime.now();
          final stats = computeStats(state.records, now);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            children: [
              Text('إحصائيات', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 14),
              if (!stats.hasData)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Icon(
                          Icons.bar_chart_outlined,
                          size: 44,
                          color: scheme.secondary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'ستظهر إحصائياتك هنا بعد أن تسجّل أول صلاة. '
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
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'إتمام آخر ٧ أيام',
                        value: stats.completion7 == null
                            ? '—'
                            : formatPercent(stats.completion7!, numerals),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'إتمام آخر ٣٠ يومًا',
                        value: stats.completion30 == null
                            ? '—'
                            : formatPercent(stats.completion30!, numerals),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        label: 'في المسجد',
                        value: stats.mosquePercent == null
                            ? '—'
                            : formatPercent(stats.mosquePercent!, numerals),
                        icon: Icons.mosque_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        label: 'أكثر صلاة تتأخر',
                        value: stats.mostDelayed?.arabicName ?? '—',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text('كل صلاة على حدة', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        for (final prayer in PrayerId.obligatory)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 64,
                                  child: Text(
                                    prayer.arabicName,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    stats.averageDelay[prayer] == null
                                        ? 'لا سجلات بعد'
                                        : 'متوسط التأخير '
                                              '${formatNumber(stats.averageDelay[prayer]!.round(), numerals)} دقيقة',
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                                Text(
                                  stats.completionByPrayer[prayer] == null
                                      ? '—'
                                      : formatPercent(
                                          stats.completionByPrayer[prayer]!,
                                          numerals,
                                        ),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text('سجل الأيام', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'اضغط أي يوم لمراجعة صلواته أو تعديلها.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              for (var offset = 0; offset < 14; offset++) ...[
                _DayRow(
                  date: DateTime(
                    now.year,
                    now.month,
                    now.day,
                  ).subtract(Duration(days: offset)),
                  state: state,
                  numerals: numerals,
                  isToday: offset == 0,
                ),
                const SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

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
                if (icon != null) ...[
                  Icon(icon, size: 16, color: scheme.secondary),
                  const SizedBox(width: 6),
                ],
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
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.date,
    required this.state,
    required this.numerals,
    required this.isToday,
  });

  final DateTime date;
  final AppState state;
  final NumeralSystem numerals;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DayDetailScreen(state: state, date: date),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  isToday
                      ? 'اليوم • ${formatDayLabel(date, numerals)}'
                      : formatDayLabel(date, numerals),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              for (final prayer in PrayerId.obligatory) ...[
                _StatusDot(record: state.recordFor(date, prayer)),
                const SizedBox(width: 6),
              ],
              Icon(Icons.chevron_left, color: scheme.outline, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.record});

  final PrayerRecord? record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final prayed = record?.prayed ?? false;
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: prayed
            ? (record!.mosque ? scheme.secondary : scheme.primary)
            : Colors.transparent,
        border: Border.all(
          color: prayed ? Colors.transparent : scheme.outlineVariant,
          width: 1.5,
        ),
      ),
    );
  }
}
