part of '../day_detail_screen.dart';

/// ورقة تحرير سجل صلاة واحدة ونتيجتها.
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
    var chosen = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      picked.hour,
      picked.minute,
    );
    // عشاء صُلّيت بعد منتصف الليل: ساعة فجرية تعني اليوم
    // التالي لا قبل أذان العشاء.
    if (chosen.isBefore(widget.scheduledAt) &&
        widget.scheduledAt.hour >= 18 &&
        chosen.hour < 12) {
      chosen = chosen.add(const Duration(days: 1));
    }
    // حدّ أدنى لوقت الأداء: الأذان نفسه. أداء قبل الأذان
    // بساعات ليس «في وقتها» ولا يُحفظ كما هو.
    if (chosen.isBefore(widget.scheduledAt)) {
      chosen = widget.scheduledAt;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('وقت الأداء لا يسبق الأذان، فحُفظ عند الأذان.'),
        ),
      );
    }
    setState(() => _prayedAt = chosen);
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
    // سجل سابق بوقت أداء قبل الأذان يُقصّ عند الحفظ أيضًا.
    final prayedAt = _prayedAt.isBefore(widget.scheduledAt)
        ? widget.scheduledAt
        : _prayedAt;
    Navigator.of(context)
        .pop(_EditResult(status: _status, mosque: _mosque, prayedAt: prayedAt));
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
              showSelectedIcon: false,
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
