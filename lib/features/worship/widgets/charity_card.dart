part of '../worship_screen.dart';

// جزء من شاشة العبادات: بطاقة الصدقة.

class _CharityCard extends StatelessWidget {
  const _CharityCard({
    required this.state,
    required this.today,
    required this.numerals,
  });

  final AppState state;
  final DateTime today;
  final NumeralSystem numerals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = state.settings;
    final weekly = settings.charityCadence == CharityCadence.weekly;
    final done = state.charityDoneFor(today);
    final due = charityDueDate(today, settings);
    final nextDue = charityDueDate(
      charityNextPeriodStart(today, settings),
      settings,
    );
    final continuity = charityDoneInLastPeriods(
      state.worshipCheckIns,
      today,
      settings,
    );
    final history = state.worshipCheckIns
        .where((c) => c.type == WorshipType.charity && c.done)
        .take(6)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              icon: Icons.volunteer_activism_outlined,
              title: 'الصدقة',
              trailing: done
                  ? Chip(
                      avatar: const Icon(Icons.check, size: 18),
                      label: const Text('تمّت'),
                    )
                  : null,
            ),
            const SizedBox(height: 10),
            Text(
              done
                  ? 'تقبّل الله منك. الموعد التالي '
                        '${formatDayLabel(nextDue, numerals)}.'
                  : weekly
                  ? 'موعدها ${formatDayLabel(due, numerals)}، '
                        'وفي أي يوم من الأسبوع تُحسب.'
                  : 'موعدها ${formatDayLabel(due, numerals)}، '
                        'وفي أي يوم من ${monthName(today.month)} تُحسب.',
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 12),
            if (done)
              OutlinedButton.icon(
                onPressed: () => state.setCharityDone(today, false),
                icon: const Icon(Icons.undo),
                label: const Text('تراجع عن التسجيل'),
              )
            else
              FilledButton.icon(
                onPressed: () => state.setCharityDone(today, true),
                icon: const Icon(Icons.check),
                label: Text(
                  weekly ? 'تمّت صدقة هذا الأسبوع' : 'تمّت صدقة هذا الشهر',
                ),
              ),
            const SizedBox(height: 16),
            SegmentedButton<CharityCadence>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: CharityCadence.weekly,
                  label: Text('أسبوعيًا'),
                ),
                ButtonSegment(
                  value: CharityCadence.monthly,
                  label: Text('شهريًا'),
                ),
              ],
              selected: {settings.charityCadence},
              onSelectionChanged: (selection) => state.updateSettings(
                settings.copyWith(charityCadence: selection.first),
              ),
            ),
            const SizedBox(height: 12),
            if (weekly)
              _WeekdayChips(
                selected: settings.charityWeekday,
                onSelected: (weekday) => state.updateSettings(
                  settings.copyWith(charityWeekday: weekday),
                ),
              )
            else
              _StepperRow(
                label: 'يوم الاستحقاق من الشهر',
                value: settings.charityMonthDay,
                numerals: numerals,
                min: 1,
                max: 28,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(charityMonthDay: value),
                ),
              ),
            // لا استمرارية بصفر لمستخدم لم يسجّل بعد.
            if (history.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'أتممتها في ${formatNumber(continuity, numerals)} من آخر '
                '${formatNumber(8, numerals)} ${weekly ? 'أسابيع' : 'شهور'}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (history.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in history)
                    Chip(
                      avatar: const Icon(Icons.check, size: 16),
                      label: Text(
                        formatDayLabel(
                          tryDateFromKey(entry.dateKey) ?? today,
                          numerals,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
