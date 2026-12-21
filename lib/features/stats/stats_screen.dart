// الإحصائيات وسجل الأيام: صورة هادئة وصادقة المقام من
// السجلات الحقيقية، بلا لغة تأنيب. «غير مسجلة» وصف للسجل،
// لا حكم على الأداء.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import '../sunnah/sunnah_models.dart';
import 'stats_models.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.state});

  final AppState state;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  StatsPeriod _period = StatsPeriod.month;

  @override
  void initState() {
    super.initState();
    // مواقيت الشهرين السابقين لتصنيف سجلات آخر ٦٠ يومًا
    // بحدودها الفعلية؛ تصل بعد أول إطار وتعيد البناء.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.state.ensureHistoryTimes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SafeArea(
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final state = widget.state;
          final numerals = state.settings.numerals;
          final now = DateTime.now();
          final stats = computePrayerStats(
            state.records,
            now,
            period: _period,
            todaySchedule: state.dayFor(now)?.times,
            schedules: state.loadedSchedules,
            lateThresholdMinutes: state.settings.lateThresholdMinutes,
          );
          final worship = computeWorshipStats(
            state.worshipCheckIns,
            state.settings,
            now,
            wirdState: state.wirdState,
            wirdEntries: state.wirdEntries,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text('إحصائيات', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'صورة هادئة لثباتك، من الصلوات التي دخل وقتها وسجّلتها.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<StatsPeriod>(
                segments: [
                  for (final period in StatsPeriod.values)
                    ButtonSegment(
                      value: period,
                      label: Text(
                        'آخر ${formatDigits(period.arabicLabel, numerals)}',
                      ),
                    ),
                ],
                selected: {_period},
                onSelectionChanged: (selection) {
                  setState(() => _period = selection.first);
                },
              ),
              const SizedBox(height: 14),
              if (!stats.hasPrayerData)
                const _EmptyPrayerStats()
              else ...[
                _HeroStats(stats: stats, numerals: numerals),
                const SizedBox(height: 12),
                _InsightCard(stats: stats, numerals: numerals),
                const SizedBox(height: 12),
                _WeeklySummaryCard(
                  summary: computeWeeklySummary(
                    state.records,
                    now,
                    todaySchedule: state.dayFor(now)?.times,
                    schedules: state.loadedSchedules,
                    lateThresholdMinutes: state.settings.lateThresholdMinutes,
                  ),
                  numerals: numerals,
                ),
                const SizedBox(height: 12),
                _SummaryGrid(stats: stats, numerals: numerals),
                const SizedBox(height: 20),
                Text('الاتجاه', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  _period == StatsPeriod.twoMonths
                      ? 'كل عمود أسبوع، وارتفاعه نسبة الصلوات المسجلة '
                            'مما دخل وقته.'
                      : 'كل عمود يوم، وارتفاعه نسبة الصلوات المسجلة '
                            'مما دخل وقته.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 8),
                _TrendCard(stats: stats, numerals: numerals),
                const SizedBox(height: 20),
                Text('كل صلاة على حدة', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'النسبة وتصنيف التوقيت والمسجد داخل الفترة المختارة نفسها.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                _BreakdownCard(stats: stats, numerals: numerals),
              ],
              const SizedBox(height: 20),
              Text('القضاء والعبادات', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              _QadaWorshipCard(
                state: state,
                worship: worship,
                numerals: numerals,
              ),
              // السنن ملخص منفصل تمامًا عن نسب الفرائض،
              // ولا يظهر أصلًا والتتبع مغلق.
              if (state.settings.sunnahEnabled) ...[
                const SizedBox(height: 20),
                Text('السنن والنوافل', style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'ملخص مستقل لا يدخل في نسب الفرائض أعلاه.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                _SunnahStatsCard(
                  summary: computeSunnahStats(
                    state.sunnahCheckIns,
                    now,
                    days: _period.days,
                  ),
                  numerals: numerals,
                ),
              ],
              const SizedBox(height: 20),
              Text('سجل الأيام', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                'اضغط أي يوم لمراجعة صلواته أو تعديلها.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              _DayLog(state: state, now: now, numerals: numerals),
              const SizedBox(height: 12),
              Text(
                'كيف تُحسب؟ المقام هو الصلوات التي دخل وقتها منذ أول '
                'سجل معروف داخل الفترة، فلا تُحتسب صلوات اليوم القادمة '
                'ولا أيام ما قبل بدء التتبع. التصنيف: الفجر في وقتها '
                'قبل الشروق وفائتة بعده، والعشاء في وقتها حتى ثلث '
                'الليل ومتأخرة بعده حتى فجر الغد وفائتة عنده '
                '(الليل من المغرب لفجر الغد)، والظهر '
                'والعصر والمغرب متأخرة بعد '
                '${formatMinutes(state.settings.lateThresholdMinutes, numerals)} '
                'من الأذان وفائتة عند الصلاة التالية. صلاة المسجد في '
                'وقتها دائمًا. «غير مسجلة» قد تعني أنها صُلّيت ولم '
                'تُسجَّل، فلا تُحتسب فائتة. السجلات المعروضة هنا آخر '
                '${formatNumber(60, numerals)} يومًا.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.7,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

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
                _LegendDot(color: scheme.secondary, label: 'يوم مكتمل'),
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
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: fraction == 0 ? 0.04 : fraction,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: complete ? scheme.secondary : scheme.primary,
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
      'في وقتها ${formatNumber(item.onTime, numerals)}',
      'متأخرة ${formatNumber(item.late, numerals)}',
      'فائتة ${formatNumber(item.missed, numerals)}',
      if (item.mosquePercent != null)
        'مسجد ${formatPercent(item.mosquePercent!, numerals)}',
      if (item.unrecorded > 0)
        '${formatNumber(item.unrecorded, numerals)} غير مسجلة',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      item.prayer.arabicName,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (highlighted) ...[
                      const SizedBox(width: 8),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('فرصة للتحسين'),
                        labelStyle: theme.textTheme.bodySmall,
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
          Text(
            details.join('، '),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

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

class _DayLog extends StatelessWidget {
  const _DayLog({
    required this.state,
    required this.now,
    required this.numerals,
  });

  final AppState state;
  final DateTime now;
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
          for (var offset = 0; offset < 14; offset++) ...[
            if (offset > 0)
              Divider(
                height: 1,
                indent: 16,
                color: theme.colorScheme.outlineVariant,
              ),
            _DayRow(
              date: DateTime(now.year, now.month, now.day - offset),
              state: state,
              numerals: numerals,
              isToday: offset == 0,
            ),
          ],
        ],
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

  PrayerTimingCategory? _categoryFor(PrayerId prayer) {
    final record = state.recordFor(date, prayer);
    if (record == null) return null;
    final schedules = state.loadedSchedules;
    return classifyPrayerRecord(
      record,
      day: schedules[dateKeyOf(date)],
      nextDay:
          schedules[dateKeyOf(DateTime(date.year, date.month, date.day + 1))],
      lateThresholdMinutes: state.settings.lateThresholdMinutes,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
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
                    ? 'اليوم، ${formatDayLabel(date, numerals)}'
                    : formatDayLabel(date, numerals),
                style: theme.textTheme.titleSmall,
              ),
            ),
            for (final prayer in PrayerId.obligatory) ...[
              _StatusDot(
                prayer: prayer,
                record: state.recordFor(date, prayer),
                category: _categoryFor(prayer),
              ),
              const SizedBox(width: 6),
            ],
            Icon(Icons.chevron_left, color: scheme.outline, size: 20),
          ],
        ),
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  const _StatusDot({
    required this.prayer,
    required this.record,
    required this.category,
  });

  final PrayerId prayer;
  final PrayerRecord? record;

  /// تصنيف التوقيت إن وُجد سجل؛ لونه: أخضر في وقتها،
  /// كهرماني متأخرة، أحمر فائتة، وذهبي لصلاة المسجد.
  final PrayerTimingCategory? category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final prayed = record?.prayed ?? false;
    final explicitNotPrayed = record != null && !record!.prayed;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amber = isDark ? IwanColors.amberDark : IwanColors.amber;
    return Semantics(
      label:
          '${prayer.arabicName}: '
          '${prayed
              ? '${record!.mosque ? 'مؤدّاة في المسجد' : 'مؤدّاة'}'
                    '${category == null ? '' : '، ${category!.arabicLabel}'}'
              : explicitNotPrayed
              ? 'مسجلة غير مؤدّاة، فائتة'
              : 'غير مسجلة'}',
      child: Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: switch (category) {
            PrayerTimingCategory.onTime =>
              record!.mosque ? scheme.secondary : scheme.primary,
            PrayerTimingCategory.late => amber,
            PrayerTimingCategory.missed => scheme.error,
            null => Colors.transparent,
          },
          border: Border.all(
            color: category == null
                ? scheme.outlineVariant
                : Colors.transparent,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
