part of '../qada_screen.dart';

// جزء من شاشة القضاء: ورقة إضافة الفوائت.

/// ورقة إضافة الفوائت: وضع الإدخال، مدخلاته، معاينة حية، تأكيد.
class _AddBalanceSheet extends StatefulWidget {
  const _AddBalanceSheet({required this.state});

  final AppState state;

  @override
  State<_AddBalanceSheet> createState() => _AddBalanceSheetState();
}

class _AddBalanceSheetState extends State<_AddBalanceSheet> {
  var _mode = QadaAddMode.days;
  final _prayerControllers = {
    for (final prayer in PrayerId.obligatory) prayer: TextEditingController(),
  };
  final _daysController = TextEditingController();
  final _monthsController = TextEditingController();
  final _daysPerMonthController = TextEditingController(
    text: '$defaultQadaDaysPerMonth',
  );
  final _noteController = TextEditingController();
  var _saving = false;

  @override
  void dispose() {
    for (final controller in _prayerControllers.values) {
      controller.dispose();
    }
    _daysController.dispose();
    _monthsController.dispose();
    _daysPerMonthController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Map<PrayerId, int> get _preview => qadaAddPreview(
    mode: _mode,
    prayerCounts: {
      for (final prayer in PrayerId.obligatory)
        prayer: parseLocalizedInt(_prayerControllers[prayer]!.text) ?? 0,
    },
    days: parseLocalizedInt(_daysController.text) ?? 0,
    months: parseLocalizedInt(_monthsController.text) ?? 0,
    daysPerMonth:
        parseLocalizedInt(_daysPerMonthController.text) ??
        defaultQadaDaysPerMonth,
  );

  int get _previewTotal => _preview.values.fold(0, (sum, value) => sum + value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final numerals = widget.state.settings.numerals;
    final preview = _preview;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إضافة فوائت للقضاء', style: theme.textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              'التقدير يكفي؛ يمكنك تعديل المتبقي في أي وقت.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<QadaAddMode>(
              showSelectedIcon: false,
              segments: [
                for (final mode in QadaAddMode.values)
                  ButtonSegment(value: mode, label: Text(mode.arabicName)),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) =>
                  setState(() => _mode = selection.first),
            ),
            const SizedBox(height: 16),
            if (_mode == QadaAddMode.prayers)
              for (final prayer in PrayerId.obligatory) ...[
                _numberField(
                  controller: _prayerControllers[prayer]!,
                  label: 'عدد صلوات ${prayer.arabicName}',
                ),
                const SizedBox(height: 10),
              ]
            else if (_mode == QadaAddMode.days) ...[
              _numberField(
                controller: _daysController,
                label: 'عدد الأيام',
                helper: 'كل يوم صلاة واحدة من كل نوع من الخمس.',
              ),
            ] else ...[
              _numberField(controller: _monthsController, label: 'عدد الشهور'),
              const SizedBox(height: 10),
              _numberField(
                controller: _daysPerMonthController,
                label: 'أيام الشهر',
                helper: 'الافتراضي ٣٠ يومًا، عدّله إن أردت قبل التأكيد.',
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'ملحوظة (اختيارية)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            Text('المعاينة: سيُضاف', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    for (final prayer in PrayerId.obligatory)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Expanded(child: Text(prayer.arabicName)),
                            Text(
                              '+${formatNumber(preview[prayer] ?? 0, numerals)}',
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    Row(
                      children: [
                        const Expanded(child: Text('المجموع')),
                        Text(
                          formatNumber(_previewTotal, numerals),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving || _previewTotal == 0 ? null : _confirm,
                    child: const Text('تأكيد الإضافة'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _numberField({
    required TextEditingController controller,
    required String label,
    String? helper,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    final note = _noteController.text.trim();
    await widget.state.addQadaBalances(
      _preview,
      note: note.isEmpty ? null : note,
    );
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('أُضيفت الفوائت.')));
  }
}
