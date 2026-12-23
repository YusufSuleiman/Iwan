// التقويم الشهري: شبكة شهر بالتاريخين الميلادي والهجري،
// اليوم مميّز، علامات أيام الصيام المجدولة والمسجلة، ونقاط
// حالة صلوات الأيام الماضية. اختيار يوم يعرض مواقيته (الخمس
// والشروق)، ولمس يوم ماضٍ يفتح تحرير
// سجلاته. المواقيت من مصدر التطبيق الحالي لأي شهر.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../prayer_times/prayer_repository.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_record.dart';
import '../worship/hijri.dart';
import '../worship/worship_models.dart';
import 'calendar_models.dart';

part 'widgets/calendar_widgets.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.state});

  final AppState state;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late int _year;
  late int _month;
  late DateTime _selected;
  PrayerMonthResult? _monthTimes;
  PrayerMonthResult? _nextMonthTimes;
  List<PrayerRecord> _monthRecords = const [];
  var _loading = true;
  var _loadToken = 0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    _selected = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    setState(() => _loading = true);
    final next = shiftMonth(_year, _month, 1);
    final results = await Future.wait([
      widget.state.monthTimes(_year, _month),
      widget.state.monthTimes(next.year, next.month),
    ]);
    final records = await widget.state.recordsForMonth(_year, _month);
    if (!mounted || token != _loadToken) return;
    setState(() {
      _monthTimes = results[0];
      _nextMonthTimes = results[1];
      _monthRecords = records;
      _loading = false;
    });
  }

  void _shift(int delta) {
    final shifted = shiftMonth(_year, _month, delta);
    setState(() {
      _year = shifted.year;
      _month = shifted.month;
      // إبقاء اليوم المختار داخل الشهر المعروض.
      final lastDay = DateTime(_year, _month + 1, 0).day;
      _selected = DateTime(_year, _month, _selected.day.clamp(1, lastDay));
    });
    _load();
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _year = now.year;
      _month = now.month;
      _selected = DateTime(now.year, now.month, now.day);
    });
    _load();
  }

  DayPrayerTimes? _timesFor(DateTime date) {
    return _monthTimes?.dayFor(date) ??
        _nextMonthTimes?.dayFor(date) ??
        widget.state.dayFor(date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final settings = widget.state.settings;
          final numerals = settings.numerals;
          final today = DateTime.now();
          final todayKey = dateKeyOf(today);
          final hijriMonthStart = hijriFromGregorian(
            DateTime(_year, _month, 1),
            adjustment: settings.hijriAdjustment,
          );
          final hijriMonthEnd = hijriFromGregorian(
            DateTime(_year, _month + 1, 0),
            adjustment: settings.hijriAdjustment,
          );
          final cells = calendarGridCells(_year, _month);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'التقويم',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  TextButton(onPressed: _goToday, child: const Text('اليوم')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    // في RTL «التالي» بصريًا لليسار؛ الأسهم حسب
                    // اتجاه الزمن: السابق يمين والتالي يسار.
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_right),
                    tooltip: 'الشهر السابق',
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${monthName(_month)} ${formatNumber(_year, numerals)}',
                          style: theme.textTheme.titleLarge,
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          hijriMonthStart.month == hijriMonthEnd.month &&
                                  hijriMonthStart.year == hijriMonthEnd.year
                              ? '${hijriMonthStart.monthName} '
                                    '${formatNumber(hijriMonthStart.year, numerals)} هـ'
                              : '${hijriMonthStart.monthName} و'
                                    '${hijriMonthEnd.monthName} '
                                    '${formatNumber(hijriMonthEnd.year, numerals)} هـ',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.secondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_left),
                    tooltip: 'الشهر التالي',
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var weekday = 1; weekday <= 7; weekday++)
                    Expanded(
                      // اسم اليوم سطر واحد ينكمش على الضيق
                      // بدل أن ينكسر حرفًا في سطر.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          weekdayName(weekday),
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  // خلايا أطول مع خط نظام أكبر حتى لا تنكمش
                  // الأرقام أكثر من اللازم.
                  childAspectRatio:
                      0.72 /
                      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
                  children: [
                    for (final cell in cells)
                      if (cell == null)
                        const SizedBox.shrink()
                      else
                        _DayCell(
                          date: cell,
                          isToday: dateKeyOf(cell) == todayKey,
                          isSelected: dateKeyOf(cell) == dateKeyOf(_selected),
                          isPast: dateKeyOf(cell).compareTo(todayKey) < 0,
                          hijriDay: hijriFromGregorian(
                            cell,
                            adjustment: settings.hijriAdjustment,
                          ).day,
                          fastingScheduled: isFastingDay(cell, settings),
                          fastingDone: widget.state.fastingDoneFor(cell),
                          dots: dateKeyOf(cell).compareTo(todayKey) <= 0
                              ? dayPrayerDots(_monthRecords, cell)
                              : const [],
                          numerals: numerals,
                          onTap: () => setState(() => _selected = cell),
                        ),
                  ],
                ),
              const SizedBox(height: 8),
              const _Legend(),
              const SizedBox(height: 16),
              _SelectedDayCard(
                state: widget.state,
                date: _selected,
                times: _timesFor(_selected),
                numerals: numerals,
                onEdit: dateKeyOf(_selected).compareTo(todayKey) <= 0
                    ? () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => DayDetailScreen(
                              state: widget.state,
                              date: _selected,
                            ),
                          ),
                        );
                        // السجلات قد تغيّرت في التحرير.
                        if (mounted) _load();
                      }
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
