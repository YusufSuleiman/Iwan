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
