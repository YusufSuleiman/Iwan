part of '../worship_screen.dart';

// جزء من شاشة العبادات: بطاقة الصيام.

class _FastingCard extends StatelessWidget {
  const _FastingCard({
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
    final todayReasons = fastingReasons(today, settings);
    final todayDone = state.fastingDoneFor(today);
    final upcoming = upcomingFastingDays(today, settings);
    final nextFast = upcoming
        .where(
          (f) => f.date.isAfter(DateTime(today.year, today.month, today.day)),
        )
        .firstOrNull;
    final monthlyDone = fastingDoneInMonth(
      state.worshipCheckIns,
      today.year,
      today.month,
    );
    final continuity = fastingDoneInLastWeeks(state.worshipCheckIns, today);
    final hijriToday = hijriFromGregorian(
      today,
      adjustment: settings.hijriAdjustment,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              icon: Icons.nightlight_outlined,
              title: 'الصيام',
              trailing: todayDone
                  ? const Chip(
                      avatar: Icon(Icons.check, size: 18),
                      label: Text('صمتَ اليوم'),
                    )
                  : null,
            ),
            const SizedBox(height: 10),
            Text(
              todayReasons.isNotEmpty
                  ? 'اليوم ${formatGregorianLabel(today, numerals)} '
                        '(${hijriToday.label(numerals)}) — '
                        '${todayReasons.join(' و')}.'
                  : 'اليوم ${formatGregorianLabel(today, numerals)} '
                        '(${hijriToday.label(numerals)})، '
                        'ليس من أيام صيامك المجدولة'
                        '${nextFast != null ? '، والتالي ${formatDayLabel(nextFast.date, numerals)}' : ''}.',
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
            ),
            const SizedBox(height: 12),
            if (todayDone)
              OutlinedButton.icon(
                onPressed: () => state.setFastingDone(today, false),
                icon: const Icon(Icons.undo),
                label: const Text('تراجع عن تسجيل صيام اليوم'),
              )
            else
              FilledButton.icon(
                onPressed: () => state.setFastingDone(today, true),
                icon: const Icon(Icons.check),
                label: const Text('سجّل صيام اليوم'),
              ),
            if (settings.fastingMonthly) ...[
              const SizedBox(height: 14),
              Text(
                'هدف ${monthName(today.month)}: صمتَ '
                '${formatNumber(monthlyDone, numerals)} من '
                '${formatNumber(settings.fastingMonthlyTarget, numerals)} '
                'أيام.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: settings.fastingMonthlyTarget == 0
                    ? 0
                    : (monthlyDone / settings.fastingMonthlyTarget)
                          .clamp(0, 1)
                          .toDouble(),
              ),
            ],
            const SizedBox(height: 16),
            Text('أنماط الصيام', style: theme.textTheme.titleMedium),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('الاثنين والخميس'),
              value: settings.fastingMonThu,
              onChanged: (value) =>
                  state.updateSettings(settings.copyWith(fastingMonThu: value)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('الأيام البيض'),
              subtitle: Text(
                '${formatNumber(13, numerals)} و${formatNumber(14, numerals)} '
                'و${formatNumber(15, numerals)} من كل شهر هجري',
              ),
              value: settings.fastingWhiteDays,
              onChanged: (value) => state.updateSettings(
                settings.copyWith(fastingWhiteDays: value),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('يوم أسبوعي أختاره'),
              value: settings.fastingWeekly,
              onChanged: (value) =>
                  state.updateSettings(settings.copyWith(fastingWeekly: value)),
            ),
            if (settings.fastingWeekly)
              _WeekdayChips(
                selected: settings.fastingWeekday,
                onSelected: (weekday) => state.updateSettings(
                  settings.copyWith(fastingWeekday: weekday),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('هدف شهري'),
              subtitle: const Text('عدد أيام صيام في الشهر الميلادي'),
              value: settings.fastingMonthly,
              onChanged: (value) => state.updateSettings(
                settings.copyWith(fastingMonthly: value),
              ),
            ),
            if (settings.fastingMonthly)
              _StepperRow(
                label: 'أيام في الشهر',
                value: settings.fastingMonthlyTarget,
                numerals: numerals,
                min: 1,
                max: 30,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(fastingMonthlyTarget: value),
                ),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'تعديل التاريخ الهجري',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: -1,
                      label: Text(formatNumber(-1, numerals)),
                    ),
                    ButtonSegment(
                      value: 0,
                      label: Text(formatNumber(0, numerals)),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('+${formatNumber(1, numerals)}'),
                    ),
                  ],
                  selected: {settings.hijriAdjustment},
                  onSelectionChanged: (selection) => state.updateSettings(
                    settings.copyWith(hijriAdjustment: selection.first),
                  ),
                ),
              ],
            ),
            Text(
              'التاريخ الهجري هنا حسابي وقد يختلف يومًا عن رؤية بلدك؛ '
              'اضبطه بالتعديل أعلاه إن لزم.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 16),
            Text('أيام الصيام القادمة', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (upcoming.isEmpty)
              Text(
                'لا أيام صيام مجدولة في الأسبوعين القادمين بالأنماط '
                'المفعّلة. فعّل نمطًا أو سجّل صيامًا متى شئت.',
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
              )
            else
              for (final fast in upcoming)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    state.fastingDoneFor(fast.date)
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    color: state.fastingDoneFor(fast.date)
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                  ),
                  title: Text(formatDayLabel(fast.date, numerals)),
                  subtitle: Text(
                    '${fast.hijri.label(numerals)} — '
                    '${fast.reasons.join(' و')}',
                  ),
                ),
            // لا استمرارية بصفر لمستخدم لم يسجّل صيامًا بعد.
            if (state.worshipCheckIns.any(
              (c) => c.type == WorshipType.fasting && c.done,
            )) ...[
              const SizedBox(height: 8),
              Text(
                'صمتَ ${formatNumber(continuity, numerals)} أيام في آخر '
                '${formatNumber(8, numerals)} أسابيع. تقبّل الله منك.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
