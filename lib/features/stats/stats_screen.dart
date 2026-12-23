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

part 'widgets/day_log_widgets.dart';
part 'widgets/prayer_summary_widgets.dart';
part 'widgets/trend_breakdown_widgets.dart';
part 'widgets/worship_stats_widgets.dart';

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
              Text(
                'إحصائيات',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<StatsPeriod>(
                showSelectedIcon: false,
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
                if (_period != StatsPeriod.week) ...[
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
                ],
                const SizedBox(height: 12),
                _SummaryGrid(stats: stats, numerals: numerals),
                const SizedBox(height: 16),
                Text(
                  _period == StatsPeriod.twoMonths
                      ? 'الاتجاه الأسبوعي'
                      : 'الاتجاه اليومي',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                _TrendCard(stats: stats, numerals: numerals),
                const SizedBox(height: 16),
                Text('كل صلاة على حدة', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                _BreakdownCard(stats: stats, numerals: numerals),
              ],
              const SizedBox(height: 16),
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
                const SizedBox(height: 16),
                Text('السنن والنوافل', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                _SunnahStatsCard(
                  summary: computeSunnahStats(
                    state.sunnahCheckIns,
                    now,
                    days: _period.days,
                    todaySchedule: state.dayFor(now)?.times,
                  ),
                  numerals: numerals,
                ),
              ],
              const SizedBox(height: 16),
              Text('سجل الأيام', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              _DayLog(state: state, now: now, numerals: numerals),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  title: const Text('كيف تُحسب؟'),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'النسبة من الصلوات التي دخل وقتها منذ بدء التتبع.\n'
                        'الفجر: قبل الشروق في وقتها، وبعده فائتة.\n'
                        'العشاء: حتى ثلث الليل في وقتها، وبعده متأخرة '
                        'حتى فجر الغد.\n'
                        'الظهر والعصر والمغرب: متأخرة بعد '
                        '${formatMinutes(state.settings.lateThresholdMinutes, numerals)} '
                        'من الأذان.\n'
                        '«غير مسجلة» لا تُحتسب فائتة.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
