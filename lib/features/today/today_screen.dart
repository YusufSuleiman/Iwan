import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../qibla/qibla.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_record.dart';

enum _PrayerState { prayed, current, next, missed, upcoming }

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.state});

  final AppState state;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;

    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final settings = state.settings;
          final today = state.dayFor(_now);
          final tomorrow = state.dayFor(_now.add(const Duration(days: 1)));
          final next = today == null ? null : _nextPrayer(today, tomorrow);
          final current = today == null ? null : _currentPrayer(today);
          final prayedCount = today == null
              ? 0
              : PrayerId.obligatory
                    .where((p) => state.recordFor(_now, p)?.prayed ?? false)
                    .length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('إيوان', style: theme.textTheme.headlineMedium),
                  IconButton(
                    tooltip: 'اتجاه القبلة',
                    icon: Icon(Icons.explore_outlined, color: scheme.secondary),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => QiblaScreen(state: state),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              // التاريخان في ركنين متقابلين: الميلادي في بداية
              // السطر (يمين في RTL) والهجري في نهايته (يسار).
              // الميلادي من تاريخ الجهاز مباشرة فيظهر حتى لو لم
              // تصل المواقيت أو غاب التسمية الهجرية (الحساب المحلي).
              // كل تاريخ في ركنه على سطر واحد: عند ضيق الشاشة أو
              // تكبير الخط يُحذف اسم اليوم من الميلادي بدل أن
              // يلتفّ «٢٠٢٦ م» لسطر ثانٍ ويكسر توازن الركنين،
              // وFittedBox حارس أخير لأطول الشهور.
              LayoutBuilder(
                builder: (context, constraints) {
                  final tight =
                      constraints.maxWidth /
                          MediaQuery.textScalerOf(context).scale(1) <
                      330;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            formatGregorianLabel(
                              _now,
                              settings.numerals,
                              includeWeekday: !tight,
                            ),
                            maxLines: 1,
                            softWrap: false,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      if (today?.hijriLabel != null) ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              formatDigits(
                                today!.hijriLabel!,
                                settings.numerals,
                              ),
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              softWrap: false,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.secondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              if (state.loading && today == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (today == null)
                _MessageCard(
                  message:
                      state.error ??
                      'المواقيت غير متاحة الآن. تحقق من الاتصال أو اختر '
                          'الحساب على الجهاز من الإعدادات.',
                  onRetry: state.refresh,
                )
              else ...[
                _HeroCard(
                  current: current,
                  currentPrayed:
                      current != null &&
                      (state.recordFor(_now, current)?.prayed ?? false),
                  next: next,
                  now: _now,
                  numerals: settings.numerals,
                  windowEnd: current == null
                      ? null
                      : _windowEnd(today, current),
                  windowStart: current == null ? null : today[current],
                  endLabel: current == null ? null : _windowEndLabel(current),
                  onMarkCurrent: current == null
                      ? null
                      : () => state.markPrayed(_now, current, today[current]),
                ),
                if (state.fellBackToLocal) ...[
                  const SizedBox(height: 10),
                  const _FallbackBadge(),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'صلوات اليوم',
                        style: theme.textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'مراجعة سجل اليوم وتعديله',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.edit_calendar_outlined, size: 20),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              DayDetailScreen(state: state, date: _now),
                        ),
                      ),
                    ),
                    _DayDots(prayedCount: prayedCount),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'الشروق ${formatTime(today[PrayerId.sunrise], settings.numerals)}',
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < PrayerId.obligatory.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 56,
                            color: scheme.outlineVariant,
                          ),
                        _PrayerRow(
                          prayer: PrayerId.obligatory[i],
                          time: today[PrayerId.obligatory[i]],
                          numerals: settings.numerals,
                          state: _stateFor(
                            today,
                            PrayerId.obligatory[i],
                            current,
                            next,
                          ),
                          record: state.recordFor(_now, PrayerId.obligatory[i]),
                          onMark: () => state.markPrayed(
                            _now,
                            PrayerId.obligatory[i],
                            today[PrayerId.obligatory[i]],
                          ),
                          onUnmark: () =>
                              state.unmarkPrayed(_now, PrayerId.obligatory[i]),
                          onAddToQada: () => _addToQada(PrayerId.obligatory[i]),
                          onMosque: (mosque) {
                            final prayer = PrayerId.obligatory[i];
                            final record = state.recordFor(_now, prayer);
                            if (record == null) {
                              state.markPrayed(
                                _now,
                                prayer,
                                today[prayer],
                                mosque: true,
                              );
                            } else {
                              state.setMosque(_now, prayer, mosque);
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _addToQada(PrayerId prayer) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.state.addQadaBalances({
      prayer: 1,
    }, note: 'فات وقتها ولم تُسجَّل مؤدّاة');
    messenger.showSnackBar(
      SnackBar(content: Text('أُضيفت ${prayer.arabicName} إلى رصيد القضاء.')),
    );
  }

  _PrayerState _stateFor(
    DayPrayerTimes today,
    PrayerId prayer,
    PrayerId? current,
    ({PrayerId id, DateTime time, bool isTomorrow})? next,
  ) {
    if (widget.state.recordFor(_now, prayer)?.prayed ?? false) {
      return _PrayerState.prayed;
    }
    if (prayer == current) return _PrayerState.current;
    if (next?.id == prayer && next?.isTomorrow == false) {
      return _PrayerState.next;
    }
    if (!_now.isBefore(_windowEnd(today, prayer))) {
      return _PrayerState.missed;
    }
    return _PrayerState.upcoming;
  }

  PrayerId? _currentPrayer(DayPrayerTimes today) {
    for (final prayer in PrayerId.obligatory) {
      if (!_now.isBefore(today[prayer]) &&
          _now.isBefore(_windowEnd(today, prayer))) {
        return prayer;
      }
    }
    return null;
  }

  DateTime _windowEnd(DayPrayerTimes today, PrayerId prayer) {
    return switch (prayer) {
      PrayerId.fajr => today[PrayerId.sunrise],
      PrayerId.dhuhr => today[PrayerId.asr],
      PrayerId.asr => today[PrayerId.maghrib],
      PrayerId.maghrib => today[PrayerId.isha],
      PrayerId.isha => DateTime(_now.year, _now.month, _now.day + 1),
      PrayerId.sunrise => today[prayer],
    };
  }

  String _windowEndLabel(PrayerId prayer) {
    return switch (prayer) {
      PrayerId.fajr => 'الشروق',
      PrayerId.dhuhr => 'العصر',
      PrayerId.asr => 'المغرب',
      PrayerId.maghrib => 'العشاء',
      PrayerId.isha => 'منتصف الليل',
      PrayerId.sunrise => 'الشروق',
    };
  }

  ({PrayerId id, DateTime time, bool isTomorrow})? _nextPrayer(
    DayPrayerTimes today,
    DayPrayerTimes? tomorrow,
  ) {
    for (final prayer in PrayerId.obligatory) {
      if (today[prayer].isAfter(_now)) {
        return (id: prayer, time: today[prayer], isTomorrow: false);
      }
    }
    if (tomorrow != null) {
      return (
        id: PrayerId.fajr,
        time: tomorrow[PrayerId.fajr],
        isTomorrow: true,
      );
    }
    return null;
  }
}

class _DayDots extends StatelessWidget {
  const _DayDots({required this.prayedCount});

  final int prayedCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < PrayerId.obligatory.length; i++)
          Container(
            margin: const EdgeInsetsDirectional.only(end: 4),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < prayedCount
                  ? IwanColors.emeraldBright
                  : scheme.outlineVariant,
            ),
          ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.current,
    required this.currentPrayed,
    required this.next,
    required this.now,
    required this.numerals,
    required this.windowStart,
    required this.windowEnd,
    required this.endLabel,
    required this.onMarkCurrent,
  });

  final PrayerId? current;
  final bool currentPrayed;
  final ({PrayerId id, DateTime time, bool isTomorrow})? next;
  final DateTime now;
  final NumeralSystem numerals;
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final String? endLabel;
  final VoidCallback? onMarkCurrent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const fg = IwanColors.heroForeground;

    return ArchCard(
      padding: const EdgeInsets.fromLTRB(28, 48, 28, 22),
      child: current != null
          ? _currentContent(theme, fg)
          : _nextContent(theme, fg),
    );
  }

  Widget _currentContent(ThemeData theme, Color fg) {
    final total = windowEnd!.difference(windowStart!).inSeconds;
    final elapsed = now.difference(windowStart!).inSeconds;
    final fraction = total <= 0 ? 0.0 : (elapsed / total).clamp(0.0, 1.0);
    return Column(
      children: [
        Text(
          'وقت صلاة',
          style: theme.textTheme.titleMedium?.copyWith(
            color: fg.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          current!.arabicName,
          style: theme.textTheme.displaySmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'الأذان ${formatTime(windowStart!, numerals)}'
          '  •  ينتهي وقتها ${formatTime(windowEnd!, numerals)}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: fg.withValues(alpha: 0.9),
          ),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            color: IwanColors.goldDark,
            backgroundColor: fg.withValues(alpha: 0.25),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              formatTime(windowStart!, numerals),
              style: theme.textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.8),
              ),
            ),
            Flexible(
              child: Text(
                'متبقٍّ من وقتها ${formatCountdown(windowEnd!.difference(now), numerals)}',
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: fg.withValues(alpha: 0.9),
                ),
              ),
            ),
            Text(
              '$endLabel ${formatTime(windowEnd!, numerals)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (currentPrayed)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: IwanColors.goldDark),
              const SizedBox(width: 8),
              Text(
                'صُلّيت، تقبّل الله',
                style: theme.textTheme.titleMedium?.copyWith(color: fg),
              ),
            ],
          )
        else
          FilledButton(
            onPressed: onMarkCurrent,
            style: FilledButton.styleFrom(
              backgroundColor: IwanColors.gold,
              foregroundColor: const Color(0xFF2A2110),
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
            ),
            child: Text('صلّيت ${current!.arabicName}'),
          ),
        if (next != null) ...[
          const SizedBox(height: 12),
          Text(
            // When the current window ends at the next prayer, the
            // "متبقٍّ من وقتها" countdown above already covers it;
            // only add a second countdown when the times differ
            // (Fajr ends at sunrise, Isha at midnight).
            'التالية ${next!.id.arabicName} '
            '${formatTime(next!.time, numerals)}'
            '${next!.time == windowEnd ? '' : ' • بعد ${formatCountdown(next!.time.difference(now), numerals)}'}',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ],
    );
  }

  Widget _nextContent(ThemeData theme, Color fg) {
    return Column(
      children: [
        Text(
          'الصلاة التالية',
          style: theme.textTheme.titleMedium?.copyWith(
            color: fg.withValues(alpha: 0.85),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          next?.id.arabicName ?? '—',
          style: theme.textTheme.displaySmall?.copyWith(
            color: fg,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        if (next != null)
          Text(
            'متبقٍّ ${formatCountdown(next!.time.difference(now), numerals)}'
            '  •  ${formatTime(next!.time, numerals)}',
            style: theme.textTheme.titleLarge?.copyWith(color: fg),
          ),
      ],
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayer,
    required this.time,
    required this.numerals,
    required this.state,
    required this.record,
    required this.onMark,
    required this.onUnmark,
    required this.onAddToQada,
    required this.onMosque,
  });

  final PrayerId prayer;
  final DateTime time;
  final NumeralSystem numerals;
  final _PrayerState state;
  final PrayerRecord? record;
  final VoidCallback onMark;
  final VoidCallback onUnmark;
  final VoidCallback onAddToQada;
  final ValueChanged<bool> onMosque;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final amber = isDark ? IwanColors.amberDark : IwanColors.amber;

    final background = switch (state) {
      _PrayerState.current =>
        isDark
            ? IwanColors.emerald.withValues(alpha: 0.35)
            : IwanColors.sand.withValues(alpha: 0.55),
      _PrayerState.missed => amber.withValues(alpha: isDark ? 0.14 : 0.10),
      _ => Colors.transparent,
    };

    return Container(
      decoration: BoxDecoration(
        color: background,
        border: state == _PrayerState.current
            ? Border.all(color: IwanColors.gold, width: 1.4)
            : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _StateIcon(state: state),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        prayer.arabicName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: state == _PrayerState.current
                              ? FontWeight.bold
                              : null,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (state == _PrayerState.current) ...[
                      const SizedBox(width: 8),
                      const _Chip(label: 'الآن', color: IwanColors.gold),
                    ] else if (state == _PrayerState.next) ...[
                      const SizedBox(width: 8),
                      _Chip(label: 'التالية', color: scheme.secondary),
                    ] else if (state == _PrayerState.missed) ...[
                      const SizedBox(width: 8),
                      _Chip(label: 'فات وقتها', color: amber),
                    ],
                  ],
                ),
              ),
              Text(
                formatTime(time, numerals),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              if (state == _PrayerState.prayed)
                TextButton(onPressed: onUnmark, child: const Text('تراجع'))
              else if (state == _PrayerState.current)
                FilledButton(
                  onPressed: onMark,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 38),
                  ),
                  child: const Text('صلّيت'),
                ),
            ],
          ),
          if (state == _PrayerState.prayed && record?.prayedAt != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'صُلّيت ${formatTime(record!.prayedAt!, numerals)}'
                      '${record!.delayMinutes == null ? '' : ' • ${formatDelay(record!.delayMinutes!, numerals)}'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  FilterChip(
                    label: const Text('في المسجد'),
                    avatar: const Icon(Icons.mosque_outlined, size: 16),
                    selected: record!.mosque,
                    showCheckmark: false,
                    onSelected: onMosque,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            )
          else if (state == _PrayerState.missed)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'لم تُسجَّل مؤدّاة',
                      style: theme.textTheme.bodySmall?.copyWith(color: amber),
                    ),
                  ),
                  TextButton(onPressed: onMark, child: const Text('صلّيتها')),
                  FilledButton.tonal(
                    onPressed: onAddToQada,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: const Text('أضف للقضاء'),
                  ),
                ],
              ),
            )
          else if (state == _PrayerState.next)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, bottom: 2),
              child: Text(
                'لم يدخل وقتها بعد',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StateIcon extends StatelessWidget {
  const _StateIcon({required this.state});

  final _PrayerState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (state) {
      _PrayerState.prayed => Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: IwanColors.emeraldBright,
        ),
        child: const Icon(Icons.check, size: 16, color: Colors.white),
      ),
      _PrayerState.current => Icon(
        Icons.radio_button_checked,
        color: IwanColors.gold,
        size: 24,
      ),
      _PrayerState.missed => Icon(
        Icons.schedule,
        color: isDark ? IwanColors.amberDark : IwanColors.amber,
        size: 22,
      ),
      _ => Icon(Icons.circle_outlined, color: scheme.outline, size: 22),
    };
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color == IwanColors.gold ? const Color(0xFF8A6D2F) : color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _FallbackBadge extends StatelessWidget {
  const _FallbackBadge();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'تعذّر الوصول لخدمة المواقيت، فهذه المواقيت بالحساب '
              'على الجهاز مؤقتًا.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('حاول مرة أخرى'),
            ),
          ],
        ),
      ),
    );
  }
}
