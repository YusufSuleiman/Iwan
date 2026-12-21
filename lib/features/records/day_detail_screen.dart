// تحرير سجلات يوم واحد (اليوم أو يوم سابق): تسجيل/إلغاء،
// علامة المسجد، تعديل وقت الأداء، وحذف السجل — مع تنبيه
// صريح عند مساس رصيد القضاء حتى لا يختل بصمت.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import 'prayer_classification.dart';
import 'prayer_record.dart';

enum _RecordStatus { prayed, notPrayed, unrecorded }

class DayDetailScreen extends StatefulWidget {
  const DayDetailScreen({super.key, required this.state, required this.date});

  final AppState state;
  final DateTime date;

  @override
  State<DayDetailScreen> createState() => _DayDetailScreenState();
}

class _DayDetailScreenState extends State<DayDetailScreen> {
  DayPrayerTimes? _times;

  /// مواقيت اليوم التالي لحساب ثلث ليل عشاء هذا اليوم وفجر غدها.
  DayPrayerTimes? _nextTimes;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    final nextDate = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day + 1,
    );
    Future.wait([
      widget.state.timesForDate(widget.date),
      widget.state.timesForDate(nextDate),
    ]).then((results) {
      if (mounted) {
        setState(() {
          _times = results[0];
          _nextTimes = results[1];
          _loading = false;
        });
      }
    });
  }

  bool get _isToday => dateKeyOf(widget.date) == dateKeyOf(DateTime.now());
  bool get _isPastDay =>
      dateKeyOf(widget.date).compareTo(dateKeyOf(DateTime.now())) < 0;

  Future<void> _editPrayer(PrayerId prayer, DayPrayerTimes times) async {
    final state = widget.state;
    final existing = state.recordFor(widget.date, prayer);
    final result = await showModalBottomSheet<_EditResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _EditPrayerSheet(
        prayer: prayer,
        date: widget.date,
        scheduledAt: existing?.scheduledAt ?? times[prayer],
        existing: existing,
        numerals: state.settings.numerals,
        isToday: _isToday,
      ),
    );
    if (result == null || !mounted) return;
    await _applyEdit(prayer, times, existing, result);
  }

  /// تطبيق التعديل مع حماية رصيد القضاء: صلاة سابقة لم تكن
  /// مؤدّاة وصارت مؤدّاة قد تكون أُضيفت للقضاء من قبل، فنسأل
  /// عن خصمها منه؛ والعكس نسأل عن إضافتها. لا تغيير صامت.
  Future<void> _applyEdit(
    PrayerId prayer,
    DayPrayerTimes times,
    PrayerRecord? existing,
    _EditResult result,
  ) async {
    final state = widget.state;
    final wasPrayed = existing?.prayed ?? false;
    final nowPrayed = result.status == _RecordStatus.prayed;

    if (_isPastDay && !wasPrayed && nowPrayed) {
      final balance = state.qadaBalances[prayer];
      if (balance > 0) {
        final choice = await _askQada(
          title: 'المتبقي من القضاء',
          body:
              'عليك قضاء متبقٍّ من ${prayer.arabicName}. إن كنت '
              'أضفت هذه الصلاة إليه عندما فاتت، فخصم واحدة الآن '
              'يمنع احتسابها مرتين.',
          primary: 'اخصم واحدة من القضاء',
          secondary: 'اترك المتبقي كما هو',
        );
        if (choice == null || !mounted) return;
        if (choice) {
          await state.adjustQada(
            prayer,
            -1,
            note: 'صُلّيت في وقتها بعد تعديل سجل ${dateKeyOf(widget.date)}',
          );
        }
      }
    }

    if (_isPastDay && wasPrayed && !nowPrayed) {
      final choice = await _askQada(
        title: 'إضافة إلى القضاء؟',
        body:
            'ستصبح ${prayer.arabicName} في هذا اليوم غير مؤدّاة. '
            'هل تُضاف واحدة إلى ما عليك من قضائها؟',
        primary: 'أضف إلى القضاء',
        secondary: 'لا تضف',
      );
      if (choice == null || !mounted) return;
      if (choice) {
        await state.addQadaBalances({
          prayer: 1,
        }, note: 'فاتت في ${dateKeyOf(widget.date)} بعد تعديل السجل');
      }
    }

    switch (result.status) {
      case _RecordStatus.prayed:
        await state.saveRecord(
          PrayerRecord(
            dateKey: dateKeyOf(widget.date),
            prayer: prayer,
            prayed: true,
            scheduledAt: existing?.scheduledAt ?? times[prayer],
            prayedAt: result.prayedAt,
            mosque: result.mosque,
          ),
        );
      case _RecordStatus.notPrayed:
        await state.markNotPrayed(widget.date, prayer, times[prayer]);
      case _RecordStatus.unrecorded:
        await state.deleteRecord(widget.date, prayer);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم حفظ تعديل ${prayer.arabicName}.')),
    );
  }

  /// true للخيار الأول، false للثاني، null للإلغاء.
  Future<bool?> _askQada({
    required String title,
    required String body,
    required String primary,
    required String secondary,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء التعديل'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(secondary),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(primary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = widget.state;
    final numerals = state.settings.numerals;
    final now = DateTime.now();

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
              Text(
                'اضغط أي صلاة لتعديل حالتها أو وقت أدائها أو '
                'علامة المسجد أو حذف سجلها.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 12),
              for (final prayer in PrayerId.obligatory) ...[
                Builder(
                  builder: (context) {
                    final record = state.recordFor(widget.date, prayer);
                    final prayed = record?.prayed ?? false;
                    final explicitNotPrayed = record != null && !prayed;
                    final entered = !_isToday || !now.isBefore(times[prayer]);
                    return Card(
                      margin: EdgeInsets.zero,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _editPrayer(prayer, times),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          // سطران: الاسم ووقت الأذان فوق، والتفاصيل
                          // تحت الاسم بعرض البطاقة كله. لو التفاصيل
                          // في عمود بجانب وقت الأذان لامتدت تحته
                          // والتصقت به، ولالتفت كلمة واحدة لسطر.
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    prayed
                                        ? Icons.check_circle
                                        : explicitNotPrayed
                                        ? Icons.cancel_outlined
                                        : Icons.circle_outlined,
                                    color: prayed
                                        ? scheme.primary
                                        : explicitNotPrayed
                                        ? scheme.error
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
                                  const SizedBox(width: 12),
                                  Text(
                                    formatTime(times[prayer], numerals),
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                    color: scheme.outline,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Padding(
                                // محاذاة التفاصيل تحت الاسم (أيقونة
                                // الحالة ٢٢ + مسافة ١٢).
                                padding: const EdgeInsetsDirectional.only(
                                  start: 34,
                                ),
                                child: Text(
                                  prayed && record?.prayedAt != null
                                      ? 'صُلّيت ${formatTime(record!.prayedAt!, numerals)}'
                                            '${record.mosque ? ' • في المسجد' : ''}'
                                            ' • ${classifyPrayerRecord(record, day: times, nextDay: _nextTimes, lateThresholdMinutes: state.settings.lateThresholdMinutes).arabicLabel}'
                                      : explicitNotPrayed
                                      ? 'مسجلة غير مؤدّاة'
                                      : entered
                                      ? 'غير مسجلة'
                                      : 'لم يدخل وقتها بعد',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    height: 1.55,
                                  ),
                                ),
                              ),
                            ],
                          ),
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

class _EditResult {
  const _EditResult({
    required this.status,
    required this.mosque,
    required this.prayedAt,
  });

  final _RecordStatus status;
  final bool mosque;
  final DateTime prayedAt;
}

class _EditPrayerSheet extends StatefulWidget {
  const _EditPrayerSheet({
    required this.prayer,
    required this.date,
    required this.scheduledAt,
    required this.existing,
    required this.numerals,
    required this.isToday,
  });

  final PrayerId prayer;
  final DateTime date;
  final DateTime scheduledAt;
  final PrayerRecord? existing;
  final NumeralSystem numerals;
  final bool isToday;

  @override
  State<_EditPrayerSheet> createState() => _EditPrayerSheetState();
}

class _EditPrayerSheetState extends State<_EditPrayerSheet> {
  late _RecordStatus _status = widget.existing == null
      ? _RecordStatus.unrecorded
      : widget.existing!.prayed
      ? _RecordStatus.prayed
      : _RecordStatus.notPrayed;
  late bool _mosque = widget.existing?.mosque ?? false;
  late DateTime _prayedAt =
      widget.existing?.prayedAt ??
      (widget.isToday ? DateTime.now() : widget.scheduledAt);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_prayedAt),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _prayedAt = DateTime(
        widget.date.year,
        widget.date.month,
        widget.date.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _save() async {
    // تأكيد صريح عند حذف سجل قائم أو قلب مؤدّاة إلى غير مؤدّاة.
    final existing = widget.existing;
    final destructive =
        existing != null &&
        ((_status == _RecordStatus.unrecorded) ||
            (existing.prayed && _status == _RecordStatus.notPrayed));
    if (destructive) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            _status == _RecordStatus.unrecorded
                ? 'حذف سجل ${widget.prayer.arabicName}؟'
                : 'تسجيلها غير مؤدّاة؟',
          ),
          content: Text(
            _status == _RecordStatus.unrecorded
                ? 'سيُحذف السجل وتعود الصلاة «غير مسجلة» في '
                      'هذا اليوم. لا يتغير ما عليك من القضاء تلقائيًا.'
                : 'ستتغير حالة الصلاة في هذا اليوم إلى '
                      '«مسجلة غير مؤدّاة».',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    Navigator.of(
      context,
    ).pop(_EditResult(status: _status, mosque: _mosque, prayedAt: _prayedAt));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'تعديل ${widget.prayer.arabicName}',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              '${formatDayLabel(widget.date, widget.numerals)} • '
              'الأذان ${formatTime(widget.scheduledAt, widget.numerals)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<_RecordStatus>(
              segments: const [
                ButtonSegment(
                  value: _RecordStatus.prayed,
                  label: Text('صُلّيت'),
                  icon: Icon(Icons.check_circle_outline),
                ),
                ButtonSegment(
                  value: _RecordStatus.notPrayed,
                  label: Text('غير مؤدّاة'),
                  icon: Icon(Icons.cancel_outlined),
                ),
                ButtonSegment(
                  value: _RecordStatus.unrecorded,
                  label: Text('حذف السجل'),
                  icon: Icon(Icons.delete_outline),
                ),
              ],
              selected: {_status},
              onSelectionChanged: (selection) =>
                  setState(() => _status = selection.first),
            ),
            if (_status == _RecordStatus.prayed) ...[
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule_outlined),
                title: const Text('وقت الأداء'),
                subtitle: Text(formatTime(_prayedAt, widget.numerals)),
                trailing: const Icon(Icons.edit_outlined),
                onTap: _pickTime,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.mosque_outlined),
                title: const Text('في المسجد'),
                value: _mosque,
                onChanged: (value) => setState(() => _mosque = value),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: const Text('حفظ التعديل')),
          ],
        ),
      ),
    );
  }
}
