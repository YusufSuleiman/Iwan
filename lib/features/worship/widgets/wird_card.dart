part of '../worship_screen.dart';

// جزء من شاشة العبادات: بطاقة ورد القرآن.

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

  Future<void> _confirmResetToday(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تصفير ورد اليوم؟'),
        content: const Text('ستُحذف صفحات اليوم المسجلة فقط.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تصفير'),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.setWirdTodayPages(0);
  }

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
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      state.logWirdPages(add);
                    },
                    child: Text('أضف ${formatNumber(add, numerals)}'),
                  ),
                FilledButton.tonal(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    state.logWirdPages(pagesPerJuz);
                  },
                  child: const Text('أضف جزءًا'),
                ),
                OutlinedButton(
                  onPressed: () => _customPages(context, todayPages),
                  child: const Text('عدد آخر أو تعديل اليوم'),
                ),
                if (todayPages > 0)
                  OutlinedButton.icon(
                    onPressed: () => _confirmResetToday(context),
                    icon: const Icon(Icons.undo),
                    label: const Text('تراجع عن اليوم'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('هدف الورد اليومي', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<WirdGoalUnit>(
              showSelectedIcon: false,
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
