// تحرير سجلات يوم واحد (اليوم أو يوم سابق): تسجيل/إلغاء،
// علامة المسجد، وتعديل وقت الأداء.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import 'prayer_record.dart';

class DayDetailScreen extends StatefulWidget {
  const DayDetailScreen({super.key, required this.state, required this.date});

  final AppState state;
  final DateTime date;

  @override
  State<DayDetailScreen> createState() => _DayDetailScreenState();
}

class _DayDetailScreenState extends State<DayDetailScreen> {
  DayPrayerTimes? _times;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    widget.state.timesForDate(widget.date).then((times) {
      if (mounted) {
        setState(() {
          _times = times;
          _loading = false;
        });
      }
    });
  }

  Future<void> _pickPrayedAt(PrayerId prayer, PrayerRecord record) async {
    final current = record.prayedAt ?? record.scheduledAt;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null || !mounted) return;
    final at = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      picked.hour,
      picked.minute,
    );
    await widget.state.setPrayedAt(widget.date, prayer, at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final numerals = state.settings.numerals;
    final now = DateTime.now();
    final isToday = dateKeyOf(widget.date) == dateKeyOf(now);

    return Scaffold(
      appBar: AppBar(title: Text(formatDayLabel(widget.date, numerals))),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          if (_loading) {
            return const Center(child: CircularProgressIndicator());
          }
          final times = _times;
          if (times == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'مواقيت هذا اليوم غير متاحة الآن.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            children: [
              for (final prayer in PrayerId.obligatory) ...[
                Builder(
                  builder: (context) {
                    final record = state.recordFor(widget.date, prayer);
                    final prayed = record?.prayed ?? false;
                    final entered =
                        !isToday || !now.isBefore(times[prayer]);
                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  prayed
                                      ? Icons.check_circle
                                      : Icons.circle_outlined,
                                  color: prayed
                                      ? scheme.primary
                                      : scheme.outline,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    prayer.arabicName,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                                Text(
                                  formatTime(times[prayer], numerals),
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (prayed)
                                  TextButton(
                                    onPressed: () => state.unmarkPrayed(
                                      widget.date,
                                      prayer,
                                    ),
                                    child: const Text('تراجع'),
                                  )
                                else
                                  FilledButton.tonal(
                                    onPressed: entered
                                        ? () => state.markPrayed(
                                            widget.date,
                                            prayer,
                                            times[prayer],
                                            // ليوم سابق: وقت الأداء الافتراضي
                                            // وقت الأذان، قابل للتعديل.
                                            at: isToday ? null : times[prayer],
                                          )
                                        : null,
                                    child: const Text('صلّيت'),
                                  ),
                              ],
                            ),
                            if (prayed && record?.prayedAt != null)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 34,
                                  top: 2,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'صُلّيت ${formatTime(record!.prayedAt!, numerals)}'
                                        '${record.delayMinutes == null ? '' : ' • ${formatDelay(record.delayMinutes!, numerals)}'}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'تعديل وقت الأداء',
                                      icon: const Icon(
                                        Icons.schedule_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _pickPrayedAt(prayer, record),
                                    ),
                                    FilterChip(
                                      label: const Text('في المسجد'),
                                      avatar: const Icon(
                                        Icons.mosque_outlined,
                                        size: 16,
                                      ),
                                      selected: record.mosque,
                                      showCheckmark: false,
                                      onSelected: (value) => state.setMosque(
                                        widget.date,
                                        prayer,
                                        value,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 6),
              ],
            ],
          );
        },
      ),
    );
  }
}
