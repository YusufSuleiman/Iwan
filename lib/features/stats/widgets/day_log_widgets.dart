part of '../stats_screen.dart';

// سجل الأيام وصف اليوم ونقطة حالة الصلاة.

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
