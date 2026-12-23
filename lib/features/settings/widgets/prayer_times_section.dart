part of '../settings_screen.dart';

// أقسام مصدر المواقيت وطريقة الحساب وتعديل الدقائق وصفوفها.

class _PrayerTimesSourceSection extends StatelessWidget {
  const _PrayerTimesSourceSection({
    required this.state,
    required this.settings,
  });

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('مصدر المواقيت'),
        SegmentedButton<PrayerTimesSourceKind>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: PrayerTimesSourceKind.api,
              label: Text('خدمة خارجية'),
              icon: Icon(Icons.cloud_outlined),
            ),
            ButtonSegment(
              value: PrayerTimesSourceKind.local,
              label: Text('حساب على الجهاز'),
              icon: Icon(Icons.phone_android_outlined),
            ),
          ],
          selected: {settings.source},
          onSelectionChanged: (selection) =>
              state.updateSettings(settings.copyWith(source: selection.first)),
        ),
        const SizedBox(height: 8),
        Text(
          settings.source == PrayerTimesSourceKind.api
              ? 'تُجلب المواقيت من خدمة AlAdhan المجانية وتُخزَّن '
                    'على جهازك شهرًا كاملًا. يُرسَل للخدمة اسم '
                    'المدينة والدولة أو إحداثيات تقريبية مقرَّبة '
                    '(بدقة نحو كيلومتر) فقط، وفقط في هذا الوضع.'
              : 'تُحسب المواقيت فلكيًا على جهازك، دون إنترنت '
                    'ودون إرسال موقعك لأي جهة.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

class _CalculationSection extends StatelessWidget {
  const _CalculationSection({required this.state, required this.settings});

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('طريقة الحساب'),
        DropdownButtonFormField<String>(
          isExpanded: true,
          initialValue: settings.method.id,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            for (final method in CalculationMethodOption.all)
              DropdownMenuItem(
                value: method.id,
                child: Text(method.arabicName, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => state.updateSettings(
            settings.copyWith(method: CalculationMethodOption.byId(id)),
          ),
        ),
        const SizedBox(height: 24),

        _SectionTitle('مذهب العصر'),
        SegmentedButton<AsrMadhab>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: AsrMadhab.majority, label: Text('الجمهور')),
            ButtonSegment(value: AsrMadhab.hanafi, label: Text('الحنفية')),
          ],
          selected: {settings.madhab},
          onSelectionChanged: (selection) =>
              state.updateSettings(settings.copyWith(madhab: selection.first)),
        ),
        const SizedBox(height: 24),

        _SectionTitle('الأرقام'),
        SegmentedButton<NumeralSystem>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: NumeralSystem.arabicIndic,
              label: Text('عربية ٠١٢٣'),
            ),
            ButtonSegment(
              value: NumeralSystem.western,
              label: Text('غربية 0123'),
            ),
          ],
          selected: {settings.numerals},
          onSelectionChanged: (selection) => state.updateSettings(
            settings.copyWith(numerals: selection.first),
          ),
        ),
        const SizedBox(height: 24),

        _SectionTitle('تعديل التاريخ الهجري'),
        Text(
          'التاريخ الهجري حسابي وقد يختلف يومًا عن رؤية بلدك؛ '
          'يؤثر في الأيام البيض للصيام.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: -1,
              label: Text(formatNumber(-1, settings.numerals)),
            ),
            ButtonSegment(
              value: 0,
              label: Text(formatNumber(0, settings.numerals)),
            ),
            ButtonSegment(
              value: 1,
              label: Text('+${formatNumber(1, settings.numerals)}'),
            ),
          ],
          selected: {settings.hijriAdjustment},
          onSelectionChanged: (selection) => state.updateSettings(
            settings.copyWith(hijriAdjustment: selection.first),
          ),
        ),
        const SizedBox(height: 24),

        _SectionTitle('تصنيف وقت الصلاة'),
        Text(
          'الظهر والعصر والمغرب تُعدّ «متأخرة في وقتها» بعد '
          'هذا الحدّ من الأذان، وفائتة عند الصلاة التالية. '
          'الفجر لا متأخرة فيه: في وقتها قبل الشروق وفائتة '
          'بعده. والعشاء في وقتها حتى ثلث الليل ومتأخرة '
          'بعده حتى فجر الغد وفائتة عنده، ويُحسب الثلث '
          'تلقائيًا من المغرب لفجر الغد. '
          'صلاة المسجد في وقتها دائمًا.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 8),
        _LateThresholdRow(
          value: settings.lateThresholdMinutes,
          numerals: settings.numerals,
          onChanged: (value) => state.updateSettings(
            settings.copyWith(lateThresholdMinutes: value),
          ),
        ),
      ],
    );
  }
}

class _TimeAdjustmentsSection extends StatelessWidget {
  const _TimeAdjustmentsSection({required this.state, required this.settings});

  final AppState state;
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle('تعديل المواقيت بالدقائق'),
        Text(
          'لمطابقة مسجدك المحلي إن اختلف بدقيقة أو أكثر. '
          'يُطبَّق على المصدرين.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        for (final prayer in PrayerId.values)
          _AdjustmentRow(
            prayer: prayer,
            value: settings.adjustmentFor(prayer),
            numerals: settings.numerals,
            onChanged: (value) {
              final adjustments = {...settings.adjustments};
              if (value == 0) {
                adjustments.remove(prayer);
              } else {
                adjustments[prayer] = value;
              }
              state.updateSettings(settings.copyWith(adjustments: adjustments));
            },
          ),
      ],
    );
  }
}

/// حدّ التأخير بالدقائق: خطوات خمس دقائق بين ٥ و١٢٠.
class _LateThresholdRow extends StatelessWidget {
  const _LateThresholdRow({
    required this.value,
    required this.numerals,
    required this.onChanged,
  });

  final int value;
  final NumeralSystem numerals;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Expanded(child: Text('متأخرة بعد الأذان بـ')),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value > 5 ? () => onChanged(value - 5) : null,
        ),
        SizedBox(
          width: 86,
          child: Text(
            formatMinutes(value, numerals),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value < 120 ? () => onChanged(value + 5) : null,
        ),
      ],
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  const _AdjustmentRow({
    required this.prayer,
    required this.value,
    required this.numerals,
    required this.onChanged,
  });

  final PrayerId prayer;
  final int value;
  final NumeralSystem numerals;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = value == 0
        ? formatNumber(0, numerals)
        : '${value > 0 ? '+' : '−'}${formatNumber(value.abs(), numerals)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(prayer.arabicName)),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            onPressed: value > -30 ? () => onChanged(value - 1) : null,
          ),
          SizedBox(
            width: 52,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: value < 30 ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}
