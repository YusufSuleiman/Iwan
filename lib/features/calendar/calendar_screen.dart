// التقويم الشهري: شبكة شهر بالتاريخين الميلادي والهجري،
// اليوم مميّز، علامات أيام الصيام المجدولة والمسجلة، ونقاط
// حالة صلوات الأيام الماضية. اختيار يوم يعرض مواقيته (الخمس
// والشروق وثلث الليل ونصفه)، ولمس يوم ماضٍ يفتح تحرير
// سجلاته. المواقيت من مصدر التطبيق الحالي لأي شهر.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../prayer_times/prayer_repository.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import '../worship/hijri.dart';
import '../worship/worship_models.dart';
import 'calendar_models.dart';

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
                      child: Text(
                        weekdayName(weekday),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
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
                  childAspectRatio: 0.72,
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
                nextTimes: _timesFor(
                  DateTime(_selected.year, _selected.month, _selected.day + 1),
                ),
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

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.isPast,
    required this.hijriDay,
    required this.fastingScheduled,
    required this.fastingDone,
    required this.dots,
    required this.numerals,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool isPast;
  final int hijriDay;
  final bool fastingScheduled;
  final bool fastingDone;
  final List<DayPrayerDot> dots;
  final NumeralSystem numerals;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      button: true,
      label:
          '${formatDayLabel(date, numerals)}، '
          'هجري ${formatNumber(hijriDay, numerals)}'
          '${fastingScheduled ? '، يوم صيام مجدول' : ''}'
          '${fastingDone ? '، صمتَه' : ''}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: isSelected
                ? scheme.primaryContainer
                : isToday
                ? scheme.secondaryContainer.withValues(alpha: 0.55)
                : null,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isToday
                  ? scheme.secondary
                  : isSelected
                  ? scheme.primary
                  : scheme.outlineVariant.withValues(alpha: 0.5),
              width: isToday || isSelected ? 1.6 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    formatNumber(date.day, numerals),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: isToday ? FontWeight.bold : null,
                    ),
                  ),
                  if (fastingScheduled || fastingDone) ...[
                    const SizedBox(width: 2),
                    Icon(
                      fastingDone
                          ? Icons.nightlight
                          : Icons.nightlight_outlined,
                      size: 12,
                      color: scheme.secondary,
                    ),
                  ],
                ],
              ),
              Text(
                formatNumber(hijriDay, numerals),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.secondary,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 3),
              if (dots.isNotEmpty)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final dot in dots)
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (dot) {
                            DayPrayerDot.prayed => scheme.primary,
                            DayPrayerDot.mosque => const Color(0xFFC2A15C),
                            DayPrayerDot.notPrayed => scheme.error,
                            DayPrayerDot.unrecorded => scheme.outlineVariant,
                          },
                        ),
                      ),
                  ],
                )
              else
                const SizedBox(height: 5),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget item(Color color, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
    Widget moon(IconData icon, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: scheme.secondary),
        const SizedBox(width: 4),
        Text(label, style: theme.textTheme.bodySmall),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        item(scheme.primary, 'مؤدّاة'),
        item(const Color(0xFFC2A15C), 'في المسجد'),
        item(scheme.error, 'غير مؤدّاة'),
        item(scheme.outlineVariant, 'غير مسجلة'),
        moon(Icons.nightlight_outlined, 'صيام مجدول'),
        moon(Icons.nightlight, 'صيام مسجل'),
      ],
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.state,
    required this.date,
    required this.times,
    required this.nextTimes,
    required this.numerals,
    required this.onEdit,
  });

  final AppState state;
  final DateTime date;
  final DayPrayerTimes? times;
  final DayPrayerTimes? nextTimes;
  final NumeralSystem numerals;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = state.settings;
    final hijri = hijriFromGregorian(
      date,
      adjustment: settings.hijriAdjustment,
    );
    final reasons = fastingReasons(date, settings);
    final dayTimes = times;

    Widget row(String label, DateTime? time, {bool bold = false}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: bold
                    ? theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      )
                    : theme.textTheme.bodyLarge,
              ),
            ),
            Text(
              time == null ? '—' : formatTime(time, numerals),
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: bold ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${formatGregorianLabel(date, numerals)}، '
              '${hijri.label(numerals)}',
              style: theme.textTheme.titleLarge,
            ),
            if (reasons.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'يوم صيام: ${reasons.join(' و')}'
                '${state.fastingDoneFor(date) ? '، صمتَه، تقبّل الله' : ''}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.secondary,
                ),
              ),
            ],
            const SizedBox(height: 10),
            if (dayTimes == null)
              Text(
                'تعذّر تحميل مواقيت هذا الشهر الآن. '
                'تحقق من الاتصال أو بدّل المصدر إلى الحساب على الجهاز.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              )
            else ...[
              row('الفجر', dayTimes[PrayerId.fajr], bold: true),
              row('الشروق', dayTimes[PrayerId.sunrise]),
              row('الظهر', dayTimes[PrayerId.dhuhr], bold: true),
              row('العصر', dayTimes[PrayerId.asr], bold: true),
              row('المغرب', dayTimes[PrayerId.maghrib], bold: true),
              row('العشاء', dayTimes[PrayerId.isha], bold: true),
              const Divider(height: 20),
              row(
                'ثلث الليل الأول ينتهي',
                nightFirstThirdEnd(
                  dayTimes[PrayerId.maghrib],
                  nextTimes?[PrayerId.fajr] ??
                      dayTimes[PrayerId.fajr].add(const Duration(days: 1)),
                ),
              ),
              row(
                'نصف الليل الشرعي',
                nightHalfEnd(
                  dayTimes[PrayerId.maghrib],
                  nextTimes?[PrayerId.fajr] ??
                      dayTimes[PrayerId.fajr].add(const Duration(days: 1)),
                ),
              ),
            ],
            if (onEdit != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('تحرير سجلات هذا اليوم'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
