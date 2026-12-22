part of '../calendar_screen.dart';

/// خلية اليوم ووسيلة الإيضاح وبطاقة اليوم المختار في التقويم.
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
