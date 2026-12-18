import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../records/prayer_record.dart';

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

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('إيوان', style: theme.textTheme.headlineMedium),
                  Icon(Icons.mosque_outlined, color: scheme.secondary),
                ],
              ),
              if (today?.hijriLabel != null) ...[
                const SizedBox(height: 2),
                Text(
                  formatDigits(today!.hijriLabel!, settings.numerals),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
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
                _HeroCard(next: next, now: _now, numerals: settings.numerals),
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
                    const SizedBox(width: 12),
                    Text(
                      'الشروق ${formatTime(today[PrayerId.sunrise], settings.numerals)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final prayer in PrayerId.obligatory) ...[
                  _PrayerTile(
                    prayer: prayer,
                    time: today[prayer],
                    numerals: settings.numerals,
                    isCurrent: _isCurrent(today, prayer),
                    isNext: next?.id == prayer && next?.isTomorrow == false,
                    record: state.recordFor(_now, prayer),
                    entered: !_now.isBefore(today[prayer]),
                    onMark: () =>
                        state.markPrayed(_now, prayer, today[prayer]),
                    onUnmark: () => state.unmarkPrayed(_now, prayer),
                    onMosque: (mosque) {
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
                  const SizedBox(height: 6),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  bool _isCurrent(DayPrayerTimes today, PrayerId prayer) {
    final start = today[prayer];
    if (_now.isBefore(start)) return false;
    final end = switch (prayer) {
      PrayerId.fajr => today[PrayerId.sunrise],
      PrayerId.dhuhr => today[PrayerId.asr],
      PrayerId.asr => today[PrayerId.maghrib],
      PrayerId.maghrib => today[PrayerId.isha],
      PrayerId.isha => DateTime(_now.year, _now.month, _now.day + 1),
      PrayerId.sunrise => start,
    };
    return _now.isBefore(end);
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.next,
    required this.now,
    required this.numerals,
  });

  final ({PrayerId id, DateTime time, bool isTomorrow})? next;
  final DateTime now;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const fg = IwanColors.heroForeground;

    return ArchCard(
      color: isDark ? IwanColors.heroBackgroundDark : IwanColors.heroBackground,
      padding: const EdgeInsets.fromLTRB(24, 44, 24, 20),
      child: Column(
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
      ),
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.prayer,
    required this.time,
    required this.numerals,
    required this.isCurrent,
    required this.isNext,
    required this.record,
    required this.entered,
    required this.onMark,
    required this.onUnmark,
    required this.onMosque,
  });

  final PrayerId prayer;
  final DateTime time;
  final NumeralSystem numerals;
  final bool isCurrent;
  final bool isNext;
  final PrayerRecord? record;

  /// هل دخل وقت الصلاة؟ قبل دخوله لا يمكن تسجيلها.
  final bool entered;
  final VoidCallback onMark;
  final VoidCallback onUnmark;
  final ValueChanged<bool> onMosque;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final prayed = record?.prayed ?? false;
    return Card(
      margin: EdgeInsets.zero,
      color: isCurrent ? scheme.primaryContainer : theme.cardTheme.color,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  prayed ? Icons.check_circle : Icons.circle_outlined,
                  color: prayed ? scheme.primary : scheme.outline,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          prayer.arabicName,
                          style: theme.textTheme.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isCurrent) ...[
                        const SizedBox(width: 8),
                        _Chip(label: 'وقتها الآن', color: scheme.primary),
                      ] else if (isNext) ...[
                        const SizedBox(width: 8),
                        _Chip(label: 'التالية', color: scheme.secondary),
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
                const SizedBox(width: 12),
                if (prayed)
                  TextButton(
                    onPressed: onUnmark,
                    child: const Text('تراجع'),
                  )
                else
                  FilledButton.tonal(
                    onPressed: entered ? onMark : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 36),
                    ),
                    child: const Text('صلّيت'),
                  ),
              ],
            ),
            if (prayed && record?.prayedAt != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 34, bottom: 4),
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
            else if (!entered && isNext)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 34, bottom: 4),
                child: Text(
                  'لم يدخل وقتها بعد',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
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
