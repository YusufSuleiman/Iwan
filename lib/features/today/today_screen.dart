import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../shared/widgets/arch_card.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import '../qibla/qibla.dart';
import '../records/day_detail_screen.dart';
import '../records/prayer_classification.dart';
import '../records/prayer_record.dart';
import '../sunnah/sunnah_card.dart';
import 'arch_sky.dart';

part 'widgets/hero_card.dart';
part 'widgets/prayer_row.dart';
part 'widgets/today_status_widgets.dart';

enum _PrayerState { prayed, current, next, missed, upcoming }

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key, required this.state, this.nowOverride});

  final AppState state;

  /// وقت ثابت للاختبارات ولقطات سماء الصلوات؛ null للوقت الحقيقي.
  final DateTime? nowOverride;

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;
  late DateTime _now = widget.nowOverride ?? DateTime.now();

  /// مواقيت الغد لنهاية نافذة العشاء عند فجرها؛ تُحدَّث مع كل بناء.
  DayPrayerTimes? _tomorrow;

  @override
  void initState() {
    super.initState();
    if (widget.nowOverride == null) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void didUpdateWidget(TodayScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.nowOverride != null &&
        widget.nowOverride != oldWidget.nowOverride) {
      _now = widget.nowOverride!;
    }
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
          _tomorrow = tomorrow;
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
                  sky: resolveArchSky(
                    today: today,
                    tomorrow: tomorrow,
                    now: _now,
                  ),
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
                    borderRadius: BorderRadius.circular(18),
                  ),
                  // حدّ البطاقة فوق المحتوى حتى لا يقطعه تظليل
                  // الصلاة الحالية عند الزوايا المدوّرة.
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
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
                          isFirst: i == 0,
                          isLast: i == PrayerId.obligatory.length - 1,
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
                          category: _categoryFor(
                            today,
                            tomorrow,
                            PrayerId.obligatory[i],
                          ),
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
                // السنن أسفل الفرائض ولا تظهر أصلًا إلا مفعّلة.
                if (settings.sunnahEnabled) ...[
                  const SizedBox(height: 20),
                  SunnahCard(state: state, date: _now),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  PrayerTimingCategory? _categoryFor(
    DayPrayerTimes today,
    DayPrayerTimes? tomorrow,
    PrayerId prayer,
  ) {
    final record = widget.state.recordFor(_now, prayer);
    if (record == null || !record.prayed) return null;
    return classifyPrayerRecord(
      record,
      day: today,
      nextDay: tomorrow,
      lateThresholdMinutes: widget.state.settings.lateThresholdMinutes,
    );
  }

  Future<void> _addToQada(PrayerId prayer) async {
    final messenger = ScaffoldMessenger.of(context);
    await widget.state.addQadaBalances({
      prayer: 1,
    }, note: 'فات وقتها ولم تُسجَّل مؤدّاة');
    messenger.showSnackBar(
      SnackBar(
        content: Text('أُضيفت ${prayer.arabicName} إلى ما عليك من القضاء.'),
      ),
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

  DateTime _windowEnd(DayPrayerTimes today, PrayerId prayer) =>
      prayerWindowEnd(today, _tomorrow, prayer);

  String _windowEndLabel(PrayerId prayer) {
    return switch (prayer) {
      PrayerId.fajr => 'الشروق',
      PrayerId.dhuhr => 'العصر',
      PrayerId.asr => 'المغرب',
      PrayerId.maghrib => 'العشاء',
      PrayerId.isha => 'الفجر',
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
