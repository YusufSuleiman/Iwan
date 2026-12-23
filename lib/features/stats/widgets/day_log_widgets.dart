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

  /// مقام يوم في السجل: ما دخل وقته منذ بدء التتبع فقط،
  /// فلا يعرض «٠/٥» قبل دخول الصلوات أو قبل أول تسجيل.
  int _dueFor(DateTime date) {
    final records = state.records;
    if (records.isEmpty) return 0;
    final firstKey = records
        .map((r) => r.dateKey)
        .reduce((a, b) => a.compareTo(b) < 0 ? a : b);
    final key = dateKeyOf(date);
    if (key.compareTo(firstKey) < 0) return 0;
    final firstIndex = records
        .where((r) => r.dateKey == firstKey)
        .map((r) => PrayerId.obligatory.indexOf(r.prayer))
        .reduce((a, b) => a < b ? a : b);
    final times = state.loadedSchedules[key];
    final todayKey = dateKeyOf(now);
    var due = 0;
    for (var i = 0; i < PrayerId.obligatory.length; i++) {
      final prayer = PrayerId.obligatory[i];
      if (key == firstKey && i < firstIndex) continue;
      final record = state.recordFor(date, prayer);
      if (key == todayKey) {
        final entered = times != null && !now.isBefore(times[prayer]);
        if (!entered && !(record?.prayed ?? false)) continue;
      }
      // عشاء أمس ما زال وقتها مفتوحًا قبل فجر اليوم.
      if (prayer == PrayerId.isha && record == null) {
        final todayFajr = state.loadedSchedules[todayKey]?[PrayerId.fajr];
        final yesterdayKey = dateKeyOf(
          DateTime(now.year, now.month, now.day - 1),
        );
        if (key == yesterdayKey &&
            todayFajr != null &&
            now.isBefore(todayFajr)) {
          continue;
        }
      }
      due++;
    }
    return due;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final legend = <(String, Color)>[
      ('في وقتها', scheme.primary),
      ('مسجد', scheme.secondary),
      ('متأخرة', isDark ? IwanColors.amberDark : IwanColors.amber),
      ('فائتة', scheme.error),
      ('غير مسجلة', IwanPalette.of(context).unrecorded),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final (label, color) in legend)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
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
                    due: _dueFor(
                      DateTime(now.year, now.month, now.day - offset),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.date,
    required this.state,
    required this.numerals,
    required this.isToday,
    required this.due,
  });

  final DateTime date;
  final AppState state;
  final NumeralSystem numerals;
  final bool isToday;

  /// صلوات اليوم الداخلة في المقام (دخل وقتها ومنذ التتبع).
  final int due;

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
            Text(
              due == 0
                  ? '—'
                  : '${formatNumber(PrayerId.obligatory.where((p) => state.recordFor(date, p)?.prayed ?? false).length, numerals)}/'
                        '${formatNumber(due, numerals)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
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
            PrayerTimingCategory.beforeTime => scheme.secondary,
            PrayerTimingCategory.pending || null => Colors.transparent,
          },
          border: Border.all(
            color: category == null || category == PrayerTimingCategory.pending
                ? IwanPalette.of(context).unrecorded
                : Colors.transparent,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
