// شاشة العبادات المتكررة: الصدقة بإيقاع أسبوعي/شهري (تم/لم يتم
// فقط، بلا مبالغ أبدًا)، والصيام بأنماطه كلها (الاثنين والخميس،
// الأيام البيض، أسبوعي، هدف شهري). لغة هادئة بلا تأنيب ولا
// سلاسل عقابية؛ الاستمرارية تُعرض كعدّ لطيف لا كسلسلة تنكسر.
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../prayer_times/numerals.dart';
import '../prayer_times/prayer_models.dart';
import 'hijri.dart';
import 'wird_models.dart';
import 'worship_models.dart';

class WorshipScreen extends StatelessWidget {
  const WorshipScreen({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final settings = state.settings;
          final numerals = settings.numerals;
          final today = DateTime.now();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text('عبادات متكررة', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text(
                'قليلٌ دائم خيرٌ من كثيرٍ منقطع. سجّل بهدوء، '
                'وكل مرة تُحسب.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 14),
              _WirdCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              _CharityCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              _FastingCard(state: state, today: today, numerals: numerals),
              const SizedBox(height: 14),
              Card(
                child: SwitchListTile(
                  secondary: const Icon(Icons.notifications_outlined),
                  title: const Text('تذكيرات العبادات'),
                  subtitle: const Text(
                    'إشعار لطيف صباح يوم الصيام وفي يوم الصدقة. '
                    'مغلقة افتراضيًا، فعّلها متى شئت.',
                  ),
                  value: settings.worshipRemindersEnabled,
                  onChanged: (value) => state.updateSettings(
                    settings.copyWith(worshipRemindersEnabled: value),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.icon, required this.title, this.trailing});

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Icon(icon, color: theme.colorScheme.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
        ?trailing,
      ],
    );
  }
}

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
            const SizedBox(height: 12),
            Text(
              'أتممتها في ${formatNumber(continuity, numerals)} من آخر '
              '${formatNumber(8, numerals)} ${weekly ? 'أسابيع' : 'شهور'}.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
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
                        formatDayLabel(DateTime.parse(entry.dateKey), numerals),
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
            const SizedBox(height: 8),
            Text(
              'صمتَ ${formatNumber(continuity, numerals)} أيام في آخر '
              '${formatNumber(8, numerals)} أسابيع. تقبّل الله منك.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekdayChips extends StatelessWidget {
  const _WeekdayChips({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (
          var weekday = DateTime.monday;
          weekday <= DateTime.sunday;
          weekday++
        )
          ChoiceChip(
            label: Text(weekdayName(weekday)),
            selected: selected == weekday,
            onSelected: (_) => onSelected(weekday),
          ),
      ],
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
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

/// بطاقة ورد القرآن: موضع الختمة وحلقة تقدمها، هدف اليوم
/// وتسجيله بأزرار سريعة أو عدد مخصص، تعديل/تراجع، ضبط
/// الموضع، سلسلة وسجل ٣٠ يومًا وتقدير الإتمام.
class _WirdCard extends StatelessWidget {
  const _WirdCard({
    required this.state,
    required this.today,
    required this.numerals,
  });

  final AppState state;
  final DateTime today;
  final NumeralSystem numerals;

  String _pages(int pages) =>
      '${formatNumber(pages, numerals)} ${pages == 1
          ? 'صفحة'
          : pages == 2
          ? 'صفحتان'
          : pages <= 10
          ? 'صفحات'
          : 'صفحة'}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = state.settings;
    final wird = state.wirdState;
    final entries = state.wirdEntries;
    final todayPages = wirdPagesOn(entries, today);
    final goal = settings.wirdDailyGoalPages;
    final goalMet = todayPages >= goal;
    final streak = wirdStreak(entries, today);
    final finish = wirdExpectedFinish(
      wird,
      entries,
      today,
      dailyGoalPages: goal,
    );
    final history = wirdHistory(entries, today);
    final maxHistory = history.fold(0, (m, d) => d.pages > m ? d.pages : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(
              icon: Icons.menu_book_outlined,
              title: 'ورد القرآن',
              trailing: goalMet
                  ? Icon(Icons.check_circle, color: theme.colorScheme.primary)
                  : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: wird.khatmaProgress,
                          strokeWidth: 9,
                          backgroundColor:
                              theme.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatPercent(wird.khatmaProgress * 100, numerals),
                            style: theme.textTheme.titleLarge,
                          ),
                          Text(
                            'من الختمة',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الصفحة ${formatNumber(wird.nextPage, numerals)} '
                        'من ${formatNumber(mushafPages, numerals)}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'سورة ${wird.surah.name}، '
                        'الجزء ${formatNumber(wird.juz, numerals)}',
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'بقي ${_pages(wird.pagesRemaining)}'
                        '${wird.completedKhatmas > 0 ? '، ختمات متمة: ${formatNumber(wird.completedKhatmas, numerals)}' : ''}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (finish != null)
                        Text(
                          'الإتمام المتوقع ${formatDayLabel(finish, numerals)} '
                          '${formatNumber(finish.year, numerals)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'ورد اليوم: ${_pages(todayPages)} من هدف ${_pages(goal)}'
              '${streak > 0 ? '، سلسلة ${formatDays(streak, numerals)}' : ''}',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: goal == 0 ? 0 : (todayPages / goal).clamp(0, 1).toDouble(),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final add in [1, 2, 5, 10])
                  FilledButton.tonal(
                    onPressed: () => state.logWirdPages(add),
                    child: Text('أضف ${formatNumber(add, numerals)}'),
                  ),
                FilledButton.tonal(
                  onPressed: () => state.logWirdPages(pagesPerJuz),
                  child: const Text('أضف جزءًا'),
                ),
                OutlinedButton(
                  onPressed: () => _customPages(context, todayPages),
                  child: const Text('عدد آخر أو تعديل اليوم'),
                ),
                if (todayPages > 0)
                  OutlinedButton.icon(
                    onPressed: () => state.setWirdTodayPages(0),
                    icon: const Icon(Icons.undo),
                    label: const Text('تراجع عن اليوم'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('هدف الورد اليومي', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<WirdGoalUnit>(
              segments: const [
                ButtonSegment(
                  value: WirdGoalUnit.pages,
                  label: Text('بالصفحات'),
                ),
                ButtonSegment(
                  value: WirdGoalUnit.ajza,
                  label: Text('بالأجزاء'),
                ),
              ],
              selected: {settings.wirdGoalUnit},
              onSelectionChanged: (selection) {
                final unit = selection.first;
                // التحويل يحفظ مقدار الهدف تقريبًا.
                final pages = unit == WirdGoalUnit.ajza
                    ? ((goal / pagesPerJuz).ceil() * pagesPerJuz)
                    : goal;
                state.updateSettings(
                  settings.copyWith(
                    wirdGoalUnit: unit,
                    wirdDailyGoalPages: pages.clamp(1, mushafPages),
                  ),
                );
              },
            ),
            _StepperRow(
              label: settings.wirdGoalUnit == WirdGoalUnit.ajza
                  ? 'أجزاء في اليوم'
                  : 'صفحات في اليوم',
              value: settings.wirdGoalUnit == WirdGoalUnit.ajza
                  ? (goal / pagesPerJuz).ceil()
                  : goal,
              numerals: numerals,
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
              subtitle: Text(
                'إشعار الساعة ${formatNumber(settings.wirdReminderHour, numerals)}'
                ':${formatNumber(0, numerals, pad: 2)} '
                'إن لم يكتمل هدف اليوم.',
              ),
              value: settings.wirdReminderEnabled,
              onChanged: (value) => state.updateSettings(
                settings.copyWith(wirdReminderEnabled: value),
              ),
            ),
            if (settings.wirdReminderEnabled)
              _StepperRow(
                label: 'ساعة التذكير',
                value: settings.wirdReminderHour,
                numerals: numerals,
                min: 0,
                max: 23,
                onChanged: (value) => state.updateSettings(
                  settings.copyWith(wirdReminderHour: value),
                ),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _setPosition(context),
              icon: const Icon(Icons.bookmark_outline),
              label: const Text('ضبط موضعي في المصحف'),
            ),
            const SizedBox(height: 16),
            Text(
              'آخر ${formatNumber(30, numerals)} يومًا: '
              '${_pages(wirdPagesInLastDays(entries, today))}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 56,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final day in history)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Tooltip(
                          message:
                              '${formatDayLabel(day.date, numerals)}: '
                              '${_pages(day.pages)}',
                          child: Container(
                            height: maxHistory == 0
                                ? 3
                                : 3 + 49 * (day.pages / maxHistory),
                            decoration: BoxDecoration(
                              color: day.pages >= goal
                                  ? theme.colorScheme.primary
                                  : day.pages > 0
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: 0.45,
                                    )
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _customPages(BuildContext context, int todayPages) async {
    final controller = TextEditingController(
      text: todayPages == 0 ? '' : formatNumber(todayPages, numerals),
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('صفحات ورد اليوم'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            labelText:
                'المجموع اليوم (${formatNumber(0, numerals)} للتراجع الكامل)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, parseLocalizedInt(controller.text)),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) await state.setWirdTodayPages(result);
  }

  Future<void> _setPosition(BuildContext context) async {
    final pageController = TextEditingController(
      text: formatNumber(state.wirdState.nextPage, numerals),
    );
    final khatmasController = TextEditingController(
      text: formatNumber(state.wirdState.completedKhatmas, numerals),
    );
    var surah = state.wirdState.surah;
    final result = await showDialog<(int, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('موضعي في المصحف'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<SurahInfo>(
                  initialValue: surah,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'السورة'),
                  items: [
                    for (final s in surahs)
                      DropdownMenuItem(
                        value: s,
                        child: Text(
                          '${formatNumber(s.number, numerals)} — ${s.name} '
                          '(صفحة ${formatNumber(s.startPage, numerals)})',
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => surah = value);
                    pageController.text = formatNumber(
                      value.startPage,
                      numerals,
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pageController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText:
                        'الصفحة التالية للقراءة '
                        '(${formatNumber(1, numerals)}–'
                        '${formatNumber(mushafPages, numerals)})',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: khatmasController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'ختمات أتممتها من قبل',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final page = parseLocalizedInt(pageController.text);
                final khatmas = parseLocalizedInt(khatmasController.text);
                if (page == null) return;
                Navigator.pop(context, (page, khatmas ?? 0));
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      await state.setWirdPosition(
        nextPage: result.$1,
        completedKhatmas: result.$2,
      );
    }
  }
}
