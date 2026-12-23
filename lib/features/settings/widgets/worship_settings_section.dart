part of '../settings_screen.dart';

// قسما ورد القرآن والسنن وصف عدّاد الورد.

class _WirdSettingsSection extends StatelessWidget {
  const _WirdSettingsSection({required this.state, required this.settings});

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('ورد القرآن'),
        Text(
          'هدف يومي على المصحف المدني (٦٠٤ صفحات)، '
          'وتذكير مسائي اختياري إن لم يكتمل. '
          'التسجيل والموضع من شاشة العبادات.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<WirdGoalUnit>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: WirdGoalUnit.pages, label: Text('بالصفحات')),
            ButtonSegment(value: WirdGoalUnit.ajza, label: Text('بالأجزاء')),
          ],
          selected: {settings.wirdGoalUnit},
          onSelectionChanged: (selection) {
            final unit = selection.first;
            final pages = unit == WirdGoalUnit.ajza
                ? ((settings.wirdDailyGoalPages / pagesPerJuz).ceil() *
                      pagesPerJuz)
                : settings.wirdDailyGoalPages;
            state.updateSettings(
              settings.copyWith(
                wirdGoalUnit: unit,
                wirdDailyGoalPages: pages.clamp(1, mushafPages),
              ),
            );
          },
        ),
        _WirdGoalRow(
          label: settings.wirdGoalUnit == WirdGoalUnit.ajza
              ? 'أجزاء في اليوم'
              : 'صفحات في اليوم',
          value: settings.wirdGoalUnit == WirdGoalUnit.ajza
              ? (settings.wirdDailyGoalPages / pagesPerJuz).ceil()
              : settings.wirdDailyGoalPages,
          numerals: settings.numerals,
          min: 1,
          max: settings.wirdGoalUnit == WirdGoalUnit.ajza ? 30 : 100,
          onChanged: (value) => state.updateSettings(
            settings.copyWith(
              wirdDailyGoalPages: settings.wirdGoalUnit == WirdGoalUnit.ajza
                  ? value * pagesPerJuz
                  : value,
            ),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تذكير الورد'),
          subtitle: const Text('إن لم يكتمل هدف اليوم'),
          value: settings.wirdReminderEnabled,
          onChanged: (value) => state.updateSettings(
            settings.copyWith(wirdReminderEnabled: value),
          ),
        ),
        if (settings.wirdReminderEnabled)
          _WirdGoalRow(
            label: 'ساعة التذكير',
            value: settings.wirdReminderHour,
            numerals: settings.numerals,
            min: 0,
            max: 23,
            onChanged: (value) => state.updateSettings(
              settings.copyWith(wirdReminderHour: value),
            ),
          ),
      ],
    );
  }
}

class _SunnahSettingsSection extends StatelessWidget {
  const _SunnahSettingsSection({required this.state, required this.settings});

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('السنن والنوافل'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('تتبع السنن اليومية'),
          subtitle: const Text(
            'الرواتب والضحى والوتر في بطاقة أسفل صلوات اليوم. '
            'مغلقة افتراضيًا؛ عند إغلاقها تختفي تمامًا ولا '
            'تدخل في نسب الفرائض أبدًا، وإحصاؤها منفصل.',
          ),
          value: settings.sunnahEnabled,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(sunnahEnabled: value)),
        ),
        if (settings.sunnahEnabled) ...[
          const SizedBox(height: 8),
          Text(
            'راتبة الظهر القبلية',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 4,
                label: Text(
                  '${formatNumber(4, settings.numerals)} ركعات قبل الظهر',
                ),
              ),
              ButtonSegment(
                value: 2,
                label: Text(
                  '${formatNumber(2, settings.numerals)} ركعتان قبل الظهر',
                ),
              ),
            ],
            selected: {settings.sunnahDhuhrBeforeRakats},
            onSelectionChanged: (selection) => state.updateSettings(
              settings.copyWith(sunnahDhuhrBeforeRakats: selection.first),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            settings.sunnahDhuhrBeforeRakats == 4
                ? 'أربع قبل الظهر وركعتان بعدها، فيكتمل مجموع '
                      'الرواتب ${formatNumber(12, settings.numerals)} ركعة: '
                      'ركعتان قبل الفجر، و${formatNumber(6, settings.numerals)} '
                      'مع الظهر، وركعتان بعد المغرب، وركعتان بعد العشاء.'
                : 'ركعتان قبل الظهر وركعتان بعدها، فيكون مجموع '
                      'الرواتب ${formatNumber(10, settings.numerals)} ركعات.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}

/// صف عدّاد بسيط لهدف الورد وساعة تذكيره.
class _WirdGoalRow extends StatelessWidget {
  const _WirdGoalRow({
    required this.label,
    required this.value,
    required this.numerals,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final NumeralSystem numerals;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text(
          formatNumber(value, numerals),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}
